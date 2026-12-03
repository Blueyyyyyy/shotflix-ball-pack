class DieRotation
{
    double x, y, z, w;

    DieRotation(double x, double y, double z, double w)
    {
        this.x = x;
        this.y = y;
        this.z = z;
        this.w = w;
    }
}

DieRotation@ dieStart;
int fortuneBody, fortuneGlass, fortuneDie, fortuneWater;
uint fortuneFace;
double fortuneScale, fortuneRollAt = -1;
bool fortuneBuilt;

DieRotation@ CombineDieRotation(const DieRotation &in a, const DieRotation &in b)
{
    return DieRotation(a.w*b.x + a.x*b.w + a.y*b.z - a.z*b.y,
                       a.w*b.y - a.x*b.z + a.y*b.w + a.z*b.x,
                       a.w*b.z + a.x*b.y - a.y*b.x + a.z*b.w,
                       a.w*b.w - a.x*b.x - a.y*b.y - a.z*b.z);
}

DieRotation@ DiePose(double now)
{
    DieRotation@ goal = dieFaces[fortuneFace];
    double t = (now - fortuneRollAt) / .54;
    if (dieStart is null || t >= 1)
        return goal;

    double blend = t * t * (3 - 2 * t);
    double dot = dieStart.x*goal.x + dieStart.y*goal.y + dieStart.z*goal.z + dieStart.w*goal.w;
    double end = dot < 0 ? -blend : blend;
    double start = 1 - blend;
    double x = start * dieStart.x + end * goal.x;
    double y = start * dieStart.y + end * goal.y;
    double z = start * dieStart.z + end * goal.z;
    double w = start * dieStart.w + end * goal.w;
    double length = Math::sqrt(x*x + y*y + z*z + w*w);
    double spin = tau * .5 * (1 - (1 - t) * (1 - t));
    DieRotation@ tumble = DieRotation(0, .8 * Math::sin(spin), .6 * Math::sin(spin), Math::cos(spin));
    return CombineDieRotation(tumble, DieRotation(x/length, y/length, z/length, w/length));
}

void TurnDie(int mesh, const DieRotation &in q)
{
    double sinPitch = 2 * (q.w*q.y - q.z*q.x);
    double pitch = -Math::asin(sinPitch > 1 ? 1 : (sinPitch < -1 ? -1 : sinPitch));
    double yaw = Math::atan2(2 * (q.w*q.z + q.x*q.y), 1 - 2 * (q.y*q.y + q.z*q.z));
    double roll = -Math::atan2(2 * (q.w*q.x + q.y*q.z), 1 - 2 * (q.x*q.x + q.y*q.y));
    Draw::Turn(mesh, pitch * degrees, yaw * degrees, roll * degrees);
}

void ClearFortune()
{
    if (fortuneBody != 0) Draw::Remove(fortuneBody);
    if (fortuneGlass != 0) Draw::Remove(fortuneGlass);
    if (fortuneDie != 0) Draw::Remove(fortuneDie);
    if (fortuneWater != 0) Draw::Remove(fortuneWater);
    fortuneBody = fortuneGlass = fortuneDie = fortuneWater = 0;
    fortuneBuilt = false;
    fortuneScale = 0;
    fortuneRollAt = -1;
    @dieStart = null;
}

void RollFortune(double now)
{
    if (fortuneRollAt >= 0 && now - fortuneRollAt < .36)
        return;
    @dieStart = DiePose(now);
    uint next = uint(PackRandom() * (dieFaces.length() - 1));
    fortuneFace = next >= fortuneFace ? next + 1 : next;
    fortuneRollAt = now;
}

void FortuneLanding(bool ground, double strength, double now)
{
    if (ground && strength >= .045)
        RollFortune(now);
}

void UpdateFortune(double x, double y, double z, double radius, double now)
{
    if (!fortuneBuilt)
    {
        fortuneBuilt = true;
        fortuneBody = Draw::Model(folder + "models/magic-8-shell.txt");
        fortuneGlass = Draw::Model(folder + "models/magic-8-lens.txt");
        fortuneDie = Draw::Model(folder + "models/magic-8-die.txt");
        fortuneWater = Draw::Model(folder + "models/magic-8-water.txt");
    }
    double scale = radius / 50;
    if (scale != fortuneScale)
    {
        Draw::Scale(fortuneBody, scale);
        Draw::Scale(fortuneGlass, scale);
        Draw::Scale(fortuneDie, scale);
        Draw::Scale(fortuneWater, scale);
        fortuneScale = scale;
    }
    float sx, sy;
    double ox, oy, oz, dx, dy, dz;
    Draw::Move(fortuneBody, x, y, z);
    Draw::Move(fortuneGlass, x, y, z);
    double ripple = Math::sin(now * 2.5);
    double sinceRoll = now - fortuneRollAt;
    if (fortuneRollAt >= 0 && sinceRoll < 1.4)
        ripple += 1.6 * Math::sin(sinceRoll * 13) * (1 - sinceRoll / 1.4);
    Draw::Move(fortuneWater, x, y, z + scale * .42 * ripple);
    if (!Camera::Project(x, y, z, sx, sy) || !Camera::Deproject(sx, sy, ox, oy, oz, dx, dy, dz))
    {
        Draw::Move(fortuneDie, x, y, z);
        return;
    }

    double yaw = Math::atan2(-dy, -dx);
    double pitch = Math::atan2(-dz, Math::sqrt(dx*dx + dy*dy));
    Draw::Turn(fortuneBody, pitch * degrees, yaw * degrees, 0);
    Draw::Turn(fortuneGlass, pitch * degrees, yaw * degrees, 0);
    Draw::Turn(fortuneWater, pitch * degrees, yaw * degrees, .9 * ripple);
    Draw::Move(fortuneDie, x - 15.2 * scale * dx, y - 15.2 * scale * dy,
               z + scale * (1.4 * Math::sin(now * 2.5 - .65) - 15.2 * dz));
    DieRotation@ around = DieRotation(0, 0, Math::sin(yaw * .5), Math::cos(yaw * .5));
    DieRotation@ tilt = DieRotation(0, -Math::sin(pitch * .5), 0, Math::cos(pitch * .5));
    double rock = .024 * Math::sin(now * 2.5 - .65);
    DieRotation@ floatPose = DieRotation(0, Math::sin(rock), 0, Math::cos(rock));
    TurnDie(fortuneDie, CombineDieRotation(CombineDieRotation(around, tilt), CombineDieRotation(floatPose, DiePose(now))));
}
