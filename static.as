const uint plasmaStrands = 11;
const uint plasmaForks = 5;
array<int> plasmaTubes(plasmaStrands * 2 + plasmaForks);
double nextArc;
double arcRadius;
double pulledUntil;
double pullX, pullY, pullZ;

void ClearPlasma()
{
    for (uint i = 0; i < plasmaTubes.length(); i++)
    {
        if (plasmaTubes[i] != 0)
            Draw::Remove(plasmaTubes[i]);
        plasmaTubes[i] = 0;
    }
    pulledUntil = 0;
    nextArc = 0;
    arcRadius = 0;
}

void Touch(double x, double y, double z, double now)
{
    pullX = x;
    pullY = y;
    pullZ = z;
    pulledUntil = now + .36;
}

void PreviewTouch(double x, double y, double z, double radius, double now)
{
    float mouseX, mouseY;
    double ox, oy, oz, dx, dy, dz;
    if (!Input::Down(Input::MouseLeft) || !Input::MousePosition(mouseX, mouseY)
        || !Camera::Deproject(mouseX, mouseY, ox, oy, oz, dx, dy, dz))
        return;

    double cx = x - ox, cy = y - oy, cz = z - oz;
    double along = cx * dx + cy * dy + cz * dz;
    double delta = along * along - (cx * cx + cy * cy + cz * cz - radius * radius);
    if (along <= 0 || delta < 0)
        return;
    double hit = along - Math::sqrt(delta);
    Touch((dx * hit - cx) / radius, (dy * hit - cy) / radius, (dz * hit - cz) / radius, now);
}

void TrackTouch(double x, double y, double z, double now)
{
    if (now < pulledUntil)
        return;
    double contact;
    if (Camera::Sweep(x, y, z + 6, x, y, z - 2, 49, contact) && contact < 1)
        Touch(0, 0, -1, now - .25);
}

void PlasmaPoint(array<double> &inout points, double x, double y, double z, double limit)
{
    double length = Math::sqrt(x * x + y * y + z * z);
    double fit = length > limit ? limit / length : 1;
    points.insertLast(x * fit);
    points.insertLast(y * fit);
    points.insertLast(z * fit);
}

int PlasmaTube(uint slot, const array<double> &in points, double width, float red, float green,
               float blue, float glow, int built)
{
    int tube = plasmaTubes[slot];
    if (tube == 0 && built < 4)
    {
        tube = Draw::Tube(points, width, red, green, blue, true);
        plasmaTubes[slot] = tube;
        built++;
    }
    else if (tube != 0)
        Draw::Retube(tube, points, width);
    if (tube != 0)
        Draw::Glow(tube, red, green, blue, glow);
    return built;
}

void ShapePlasma(double radius, double now)
{
    bool touched = now < pulledUntil;
    double limit = radius * .950;
    int built = 0;
    for (uint i = 0; i < plasmaStrands; i++)
    {
        double theta = i * 2.399963 + now * .57 + .17 * Math::sin(now * 1.8 + i);
        double up = .89 * (1 - 2 * (i + .5) / plasmaStrands) + .10 * Math::sin(i * 2.31 + now * 1.8);
        double radial = Math::sqrt(1 - up * up);
        double ax = radial * Math::cos(theta), ay = radial * Math::sin(theta), az = up;
        bool focused = touched && i == 0;
        if (touched && i < 4)
        {
            double drift = focused ? 0 : .075 + .026 * i;
            ax = pullX + drift * ax;
            ay = pullY + drift * ay;
            az = pullZ + drift * az;
        }
        double norm = Math::sqrt(ax * ax + ay * ay + az * az);
        ax /= norm;
        ay /= norm;
        az /= norm;
        double tx = -ay, ty = ax, tz = 0;
        if (Math::abs(az) > .88)
        {
            tx = az;
            ty = 0;
            tz = -ax;
        }
        double tangent = Math::sqrt(tx * tx + ty * ty + tz * tz);
        tx /= tangent;
        ty /= tangent;
        tz /= tangent;
        double ux = ay * tz - az * ty, uy = az * tx - ax * tz, uz = ax * ty - ay * tx;
        array<double> points, tip;
        for (int p = 0; p <= 17; p++)
        {
            double t = p / 17.0;
            double distance = radius * (.12 + .83 * t);
            double curl = radius * Math::sin(3.141593 * t);
            double drift = curl * (.17 * Math::sin(t * 10 + i * 2.1 + now * 7.0)
                                   + .032 * Math::sin(t * 24 - i - now * 12));
            double wave = curl * (.115 * Math::cos(t * 7.5 + i * 1.87 - now * 5)
                                  + .023 * Math::cos(t * 22 + i + now * 10));
            double px = ax * distance + tx * drift + ux * wave;
            double py = ay * distance + ty * drift + uy * wave;
            double pz = az * distance + tz * drift + uz * wave;
            if (p <= 16)
                PlasmaPoint(points, px, py, pz, limit);
            if (p >= 15)
                PlasmaPoint(tip, px, py, pz, limit);
        }
        double width = radius / 50 * (focused ? .88 : .35 + .07 * (i % 3));
        float red = i % 4 == 0 ? .48f : (i % 4 == 3 ? .30f : .075f);
        float green = i % 4 == 0 ? .74f : (i % 4 == 3 ? .27f : .46f);
        float pulse = 1.7f + .55f * float(Math::sin(now * 12 + i * 3.9));
        built = PlasmaTube(i, points, width, red, green, 1.f, focused ? 3.3f : pulse, built);
        built = PlasmaTube(plasmaStrands + i, tip, width * 1.24, .98f, .105f, .42f, pulse * .86f, built);

        if (i >= plasmaForks)
            continue;
        uint start = (7 + i % 3) * 3;
        array<double> branch = {points[start], points[start + 1], points[start + 2]};
        double side = i % 2 == 0 ? 1 : -1;
        for (int p = 1; p <= 7; p++)
        {
            double t = p / 7.0;
            double spread = radius * side * t * (.25 + .08 * Math::sin(t * 7 + i + now * 9));
            double progress = radius * .36 * t;
            PlasmaPoint(branch, points[start] + ax * progress + tx * spread,
                        points[start + 1] + ay * progress + ty * spread,
                        points[start + 2] + az * progress + tz * spread, limit);
        }
        built = PlasmaTube(plasmaStrands * 2 + i, branch, radius / 50 * .24, .22f, .37f, 1.f, pulse * .63f, built);
    }
}

void Plasma(double x, double y, double z, double radius, double now)
{
    if (now >= nextArc || radius != arcRadius)
    {
        nextArc = now + .048;
        arcRadius = radius;
        ShapePlasma(radius, now);
    }
    for (uint i = 0; i < plasmaTubes.length(); i++)
        if (plasmaTubes[i] != 0)
            Draw::Move(plasmaTubes[i], x, y, z);
}
