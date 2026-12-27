const array<string> ids = {"chalk-line", "bubble-wrap", "iron-bloom", "shotflix",
                           "riso-pop", "jelly-mold", "wood-inlay", "static-ball", "tornado", "magic-8-ball"};
const array<string> names = {"Chalk Line", "Bubble Wrap", "Iron Bloom", "ShotFlix",
                             "Riso Pop", "Jelly Mold", "Wood Inlay", "Static Ball", "Tornado", "Magic 8 Ball"};
const string prefix = "shotflix-ball-pack.";
const double tau = 6.283185307179586;
const double degrees = 57.29577951308232;
const double rampMinDrop = 160;
const double rampMinImpact = .27;
// The rolling ball's visible Sphere component scales every attached skin by 0.95.
const double rollingSkinScale = .95;

class Mark
{
    int shape;
    double born;
    double life;
    float opacity;
}

class Filing
{
    int shape;
    double azimuth;
    double latitude;
}

string folder;
string equipped;
string savedBall;
string restoreBall;
string respawnSkin;
int countdownBall;
uint registered;
uint loaded;
uint popVariant;
uint packSeed;
int mapNumber = -1;
int lastRunId = -1;
int lastRespawns;
int lastFalls;
bool recoveringSkin;
bool rebuildAfterCountdown;
bool hadBall;
bool hasChalkPoint;
bool trackingDrop;
double lastX, lastY, lastZ;
double peakZ;
double chalkX, chalkY, chalkZ;
double nextChalk;
double lastLanding;
double popAt;
double popVolume;
int popsLeft;
int ramp;
int rampDeck, rampBeams;
bool rampActive;
uint rampStages;
array<int> rampWire;
double rampX, rampY, rampZ, rampPitch, rampYaw, rampRoll, rampScale;
double rampDirX, rampDirY, rampDirZ;
double rampBorn;
double filingsBorn;
array<Mark@> marks;
array<Filing@> filings;

void Main()
{
    folder = Plugins::Folder();
    savedBall = restoreBall = Storage::Get("equipped-ball", "");
    MakeColorMenu();
    MakePackInfo();
}

double PackRandom()
{
    if (packSeed == 0)
        packSeed = uint(Host::Time() * 1000000);
    packSeed = packSeed * 1664525 + 1013904223;
    return double(packSeed >> 8) / 16777216;
}

void OnDisabled()
{
    ClearEffects();
    for (uint i = 0; i < ids.length(); ++i)
        Cosmetics::RemoveBall(prefix + ids[i]);
}

void RegisterNext()
{
    if (registered == ids.length())
        return;

    string id = ids[registered];
    if (Cosmetics::AddBall(prefix + id, names[registered], "", folder + "previews/" + id + ".png",
                           folder + "models/" + id + ".txt"))
        loaded++;
    else
    {
        if (restoreBall == prefix + id)
            restoreBall = "";
        Log::Warn("Could not load " + names[registered]);
    }

    registered++;
    if (registered == ids.length())
        Log::Info("Loaded " + loaded + "/" + ids.length() + " ShotFlix balls");
}

string RememberBall()
{
    string selected = Cosmetics::Equipped(Cosmetics::Ball);
    if (restoreBall != "")
    {
        if (selected == "" && registered == ids.length() && Cosmetics::Equip(Cosmetics::Ball, restoreBall))
            selected = restoreBall;
        if (selected == "")
            return selected;
        restoreBall = "";
    }

    string ownBall = selected.findFirst(prefix) == 0 ? selected : "";
    if (ownBall != savedBall)
    {
        savedBall = ownBall;
        Storage::Set("equipped-ball", ownBall);
    }
    return selected;
}

void ClearCountdownBall()
{
    if (countdownBall == 0)
        return;
    Draw::Remove(countdownBall);
    countdownBall = 0;
    Race::HideBall(false);
}

void ClearEffects()
{
    ClearCountdownBall();
    ClearPlasma();
    ClearTint();
    ClearTornado();
    ClearFortune();
    jellyX = jellyY = jellyZ = 0;
    jellyW = 1;
    Draw::Clear();
    marks.resize(0);
    filings.resize(0);
    rampWire.resize(0);
    ramp = rampDeck = rampBeams = 0;
    rampActive = false;
    trackingDrop = false;
    popsLeft = 0;
    hasChalkPoint = false;
    nextChalk = 0;
    lastLanding = -1;
}

void KeepMark(int shape, double now, double life, float opacity)
{
    if (shape == 0)
        return;
    if (marks.length() >= 64)
    {
        Draw::Remove(marks[0].shape);
        marks.removeAt(0);
    }

    Mark@ mark = Mark();
    mark.shape = shape;
    mark.born = now;
    mark.life = life;
    mark.opacity = opacity;
    marks.insertLast(mark);
}

void Chalk(double x, double y, double z, double now)
{
    double contact, floor;
    if (!Camera::Sweep(x, y, z + 8, x, y, z - 2, 49, contact) || contact >= 1
        || !Camera::Sweep(x, y, z - 39, x, y, z - 66, 1, floor) || floor >= 1)
    {
        hasChalkPoint = false;
        nextChalk = now;
        return;
    }
    if (now < nextChalk)
        return;
    nextChalk = now + .055;

    double floorZ = z - 38 - 27 * floor;
    double dx = x - chalkX, dy = y - chalkY, dz = floorZ - chalkZ;
    double distance = dx * dx + dy * dy;
    if (hasChalkPoint && distance < 16 && Math::abs(dz) < 4)
        return;
    if (hasChalkPoint && distance < 68000 && Math::abs(dz) < 95)
    {
        array<double> line = {chalkX, chalkY, chalkZ, x, y, floorZ};
        KeepMark(Draw::Tube(line, 3.1, .12f, .55f, .88f, false, .68f), now, 2.7, .68f);
    }
    hasChalkPoint = true;
    chalkX = x;
    chalkY = y;
    chalkZ = floorZ;
}

void Bubbles(double x, double y, double z, double strength, double now)
{
    int count = strength > .63 ? 3 : (strength > .32 ? 2 : 1);
    for (int j = 0; j < count; j++)
    {
        double angle = j * 2.4 + now;
        double cx = x + 35 * Math::cos(angle);
        double cy = y + 35 * Math::sin(angle);
        array<double> circle;
        for (int i = 0; i <= 12; i++)
        {
            double a = tau * i / 12;
            double radius = 8 + j * 2.5;
            circle.insertLast(cx + radius * Math::cos(a));
            circle.insertLast(cy + radius * Math::sin(a));
            circle.insertLast(z + 4 + j * 4);
        }
        KeepMark(Draw::Tube(circle, 1.1, 1.f, .85f, .64f, false, .80f), now, .27 + j * .04, .80f);
    }
    popsLeft = count;
    popAt = now;
    popVolume = .29 + .19 * strength;
}

void Scatter(double now)
{
    for (uint i = 0; i < filings.length(); i++)
        Draw::Remove(filings[i].shape);
    filings.resize(0);

    for (int i = 0; i < 12; i++)
    {
        int id = Draw::Ball(1.6 + (i % 3) * .42, .024f, .031f, .044f, false);
        if (id == 0)
            continue;
        Filing@ speck = Filing();
        speck.shape = id;
        speck.azimuth = i * 2.39996;
        speck.latitude = (i - 5.5) * .19;
        filings.insertLast(speck);
    }
    filingsBorn = now;
}

void ClearRampWire()
{
    for (uint i = 0; i < rampWire.length(); i++)
        Draw::Remove(rampWire[i]);
    rampWire.resize(0);
}

void ClearRamp()
{
    ClearRampWire();
    if (ramp != 0)
        Draw::Remove(ramp);
    if (rampDeck != 0)
        Draw::Remove(rampDeck);
    if (rampBeams != 0)
        Draw::Remove(rampBeams);
    ramp = rampDeck = rampBeams = 0;
    rampActive = false;
}

void PlaceRampShape(int shape, double slide = 0, double raise = 0)
{
    Draw::Scale(shape, rampScale);
    Draw::Move(shape, rampX + slide * rampDirX, rampY + slide * rampDirY,
               rampZ + slide * rampDirZ + raise);
    Draw::Turn(shape, rampPitch, rampYaw, rampRoll);
}

void BuildRamp(double x, double y, double z, double nx, double ny, double nz,
               double yaw, double scale, double now)
{
    ClearRamp();

    double fx = Math::cos(yaw), fy = Math::sin(yaw);
    double sx = -fy, sy = fx;
    double offsetX = (sx * 104 + fx * 5) * scale, offsetY = (sy * 104 + fy * 5) * scale;
    double grade = (fx * nx + fy * ny) / nz;
    double camber = (sx * nx + sy * ny) / nz;
    rampX = x + offsetX;
    rampY = y + offsetY;
    rampZ = z - (offsetX * nx + offsetY * ny) / nz + 2;
    double pitch = -Math::atan2(grade, 1);
    rampPitch = pitch * degrees;
    rampYaw = yaw * degrees;
    rampRoll = degrees * Math::atan2(camber, 1);
    rampScale = scale;
    rampDirX = fx * Math::cos(pitch) * scale;
    rampDirY = fy * Math::cos(pitch) * scale;
    rampDirZ = Math::sin(pitch) * scale;
    rampBorn = now;
    rampStages = 0;
    rampActive = true;
}

void AppendSegment(array<double> &inout lines, double ax, double ay, double az, double bx, double by, double bz)
{
    lines.insertLast(ax);
    lines.insertLast(ay);
    lines.insertLast(az);
    lines.insertLast(bx);
    lines.insertLast(by);
    lines.insertLast(bz);
}

void BuildRampWire(uint stage)
{
    array<double> lines;
    if (stage < 3)
    {
        for (uint section = stage * 4; section < (stage + 1) * 4; section++)
        {
            double t = section / 12.0, next = (section + 1) / 12.0;
            double x = 140 * t, y = 140 * next;
            double z = 16 + 60 * Math::pow(t, 2.25), top = 16 + 60 * Math::pow(next, 2.25);
            AppendSegment(lines, x, -41, z, y, -41, top);
            AppendSegment(lines, x, 41, z, y, 41, top);
            AppendSegment(lines, x, -41, z, x, 41, z);
            if (section % 2 == 0)
            {
                AppendSegment(lines, x, -41, 8, x, -41, z);
                AppendSegment(lines, x, 41, 8, x, 41, z);
            }
        }
    }
    else
    {
        AppendSegment(lines, 140, -56, 76, 228, -56, 76);
        AppendSegment(lines, 140, 56, 76, 228, 56, 76);
        AppendSegment(lines, 140, -56, 76, 140, 56, 76);
        AppendSegment(lines, 184, -56, 76, 184, 56, 76);
        AppendSegment(lines, 228, -56, 76, 228, 56, 76);
        for (uint leg = 0; leg < 4; leg++)
        {
            double x = leg < 2 ? 151 : 218, y = leg % 2 == 0 ? -48 : 48;
            AppendSegment(lines, x, y, 0, x, y, 76);
        }
    }
    int shape = Draw::Segments(lines, 1.3, .11f, .62f, 1.f, true);
    if (shape != 0)
    {
        PlaceRampShape(shape);
        Draw::Glow(shape, .11f, .62f, 1.f, 2.8f);
        rampWire.insertLast(shape);
    }
}

void SpawnRampPieces()
{
    rampBeams = Draw::Model(folder + "models/landing-beams.txt");
    rampDeck = Draw::Model(folder + "models/landing-deck.txt");
    ramp = Draw::Model(folder + "models/landing-slope.txt");
    if (rampBeams != 0 && rampDeck != 0 && ramp != 0)
        PlaceRampShape(rampBeams);
    else
    {
        ClearRamp();
        ramp = Draw::Model(folder + "models/landing-ramp.txt");
        if (ramp == 0)
            ramp = Draw::Model(folder + "models/landing-ramp-fallback.txt");
        rampActive = ramp != 0;
        if (rampActive)
            PlaceRampShape(ramp);
    }
    ClearRampWire();
}

void UpdateRamp(double now, bool preview, bool hasBall)
{
    if (!rampActive)
        return;
    double age = now - rampBorn;
    if ((!preview && !hasBall) || age >= (preview ? 1.95 : 1.68))
    {
        ClearRamp();
        return;
    }
    if (age < .40)
    {
        while (rampStages < 4 && age >= .085 * rampStages)
            BuildRampWire(rampStages++);
        return;
    }

    if (ramp == 0)
        SpawnRampPieces();
    if (rampDeck == 0)
        return;

    double deckTime = (age - .40) / .46;
    double rampTime = (age - .40) / .64;
    double lift = deckTime < 1 ? 66 * (1 - deckTime * deckTime) : 0;
    double slide = rampTime < 1 ? -85 * Math::pow(1 - rampTime, 3) : 0;
    PlaceRampShape(rampDeck, 0, lift * rampScale);
    PlaceRampShape(ramp, slide);
}

void LandingRamp(double x, double y, double z, double nx, double ny, double nz, double now)
{
    if (nz < .73)
        return;
    double vx, vy, vz;
    Race::BallVelocity(vx, vy, vz);
    double yaw = Math::atan2(vy, vx);
    if (vx * vx + vy * vy < 3600)
    {
        double ox, oy, oz, dx, dy, dz;
        float width, height;
        if (UI::ScreenSize(width, height) && Camera::Deproject(width / 2, height / 2, ox, oy, oz, dx, dy, dz))
            yaw = Math::atan2(dy, dx);
    }
    BuildRamp(x, y, z, nx, ny, nz, yaw, 1, now);
}

void UpdateEffects(double x, double y, double z, double now)
{
    for (int i = int(marks.length()) - 1; i >= 0; i--)
    {
        Mark@ mark = marks[i];
        double age = (now - mark.born) / mark.life;
        if (age >= 1)
        {
            Draw::Remove(mark.shape);
            marks.removeAt(i);
        }
        else
            Draw::Fade(mark.shape, mark.opacity * float(1 - age) * float(1 - age));
    }

    if (popsLeft > 0 && now >= popAt)
    {
        string sound = folder + "sounds/pop-" + (popVariant + 1) + ".wav";
        Draw::Sound(sound, popVolume, 1);
        popVariant = (popVariant + 1) % 3;
        popsLeft--;
        popVolume *= .78;
        popAt = now + .052;
    }

    double travel = (now - filingsBorn) / .53;
    if (filings.length() > 0 && travel >= 1)
    {
        for (uint i = 0; i < filings.length(); i++)
            Draw::Remove(filings[i].shape);
        filings.resize(0);
    }
    for (uint i = 0; i < filings.length(); i++)
    {
        Filing@ speck = filings[i];
        double radius = 50 + 30 * Math::sin(3.141593 * travel);
        double angle = speck.azimuth + 1.4 * travel;
        double planar = radius * Math::cos(speck.latitude);
        Draw::Move(speck.shape, x + planar * Math::cos(angle), y + planar * Math::sin(angle),
                   z + radius * Math::sin(speck.latitude));
    }
}

void Update(float dt)
{
    UpdatePackInfo();
    RegisterNext();
    bool restoringSkin = respawnSkin != "";
    if (restoringSkin)
    {
        if (Cosmetics::Equipped(Cosmetics::Ball) == "")
            Cosmetics::Equip(Cosmetics::Ball, respawnSkin);
        respawnSkin = "";
    }

    double x, y, z;
    bool hasBall = Race::BallPosition(x, y, z);
    string selected = RememberBall();
    int currentMap = Host::MapNumber();
    int runId = Race::RunId();
    int respawns = Race::Respawns();
    int falls = Race::Falls();
    bool sameSkin = currentMap == mapNumber && selected == equipped && selected.findFirst(prefix) == 0;
    recoveringSkin = sameSkin && (recoveringSkin || falls > lastFalls);
    bool respawned = hasBall && currentMap == mapNumber &&
                     ((runId >= 0 && (!hadBall || runId != lastRunId)) || respawns != lastRespawns);
    rebuildAfterCountdown = sameSkin && (rebuildAfterCountdown || (recoveringSkin && respawned));
    lastRunId = runId;
    lastRespawns = respawns;
    lastFalls = falls;

    if (rebuildAfterCountdown && hasBall && Race::IsActive() && Cosmetics::Equip(Cosmetics::Ball, ""))
    {
        respawnSkin = selected;
        recoveringSkin = false;
        rebuildAfterCountdown = false;
    }

    double dx = x - lastX, dy = y - lastY, dz = z - lastZ;
    bool jumped = hasBall && hadBall && dx * dx + dy * dy + dz * dz > 560 * 560
                  && dt < .075;
    bool reset = currentMap != mapNumber || selected != equipped || hadBall != hasBall || jumped || respawned;
    if (reset)
        ClearEffects();
    // Re-equipping during the countdown restarts it. Show a separate model
    // until the host can rebuild the worn skin after the countdown.
    if (rebuildAfterCountdown && hasBall)
    {
        if (countdownBall == 0)
        {
            countdownBall = Draw::Model(folder + "models/" + selected.substr(prefix.length()) + ".txt");
            if (countdownBall != 0)
            {
                Draw::Scale(countdownBall, rollingSkinScale);
                Race::HideBall(true);
            }
        }
        if (countdownBall != 0)
            Draw::Move(countdownBall, x, y, z);
    }
    else if (!restoringSkin && respawnSkin == "")
        ClearCountdownBall();

    equipped = selected;
    mapNumber = currentMap;
    hadBall = hasBall;
    lastX = x;
    lastY = y;
    lastZ = z;

    double now = Host::Time();
    bool tornado = equipped == prefix + "tornado";
    bool magic = equipped == prefix + "magic-8-ball";
    double px, py, pz, radius, facing;
    bool preview = Cosmetics::PreviewBall(px, py, pz, radius, facing);
    if (UpdateColorMenu(selected, preview))
        BuildRamp(px, py, pz - radius, 0, 0, 1, (facing - 180) / degrees, radius / 50, now);

    if (preview)
        UpdateTint(selected, px, py, pz, radius, true, now);
    else if (hasBall)
        UpdateTint(selected, x, y, z, 50, false, now, reset ? 0 : dx, reset ? 0 : dy);
    else
        ClearTint();

    bool staticBall = equipped == prefix + "static-ball";
    if (staticBall && preview)
    {
        PreviewTouch(px, py, pz, radius, now);
        Plasma(px, py, pz, radius, now);
    }
    if (staticBall && !preview && !hasBall && nextArc != 0)
        ClearPlasma();

    bool shotflix = selected == prefix + "shotflix" && hasBall;
    if (shotflix)
    {
        if (!trackingDrop || z > peakZ)
            peakZ = z;
        trackingDrop = true;
    }
    double strength, hx, hy, hz, nx, ny, nz;
    bool ground;
    while (Race::NextBounce(strength, hx, hy, hz, nx, ny, nz, ground))
    {
        if (magic && hasBall && !preview && !reset)
            FortuneLanding(ground, strength, now);
        if (staticBall && hasBall && !jumped)
            Touch(-nx, -ny, -nz, now);
        if (shotflix && ground && nz >= .73)
        {
            double fall = peakZ - (hz + 50 * nz);
            peakZ = z;
            if (!jumped && !rampActive && strength >= rampMinImpact && fall >= rampMinDrop)
                LandingRamp(hx, hy, hz, nx, ny, nz, now);
        }
        if (!hasBall || jumped || !ground || now - lastLanding < .095)
            continue;
        if (equipped == prefix + "bubble-wrap")
            Bubbles(hx, hy, hz, strength, now);
        else if (equipped == prefix + "iron-bloom" && strength >= .32)
            Scatter(now);
        else
            continue;
        lastLanding = now;
    }

    if (tornado || magic)
    {
        if (preview || hasBall)
        {
            if (!preview)
            {
                px = x;
                py = y;
                pz = z;
                radius = 50;
            }
            if (tornado)
                UpdateTornado(px, py, pz, radius, now);
            else
                UpdateFortune(px, py, pz, preview ? radius : radius * rollingSkinScale, now);
        }
        else if (tornado && stormNext != 0)
            ClearTornado();
        else if (magic && fortuneBuilt)
            ClearFortune();
    }

    if (shotflix)
    {
        double contact;
        if (Camera::Sweep(x, y, z + 6, x, y, z - 2, 49, contact) && contact < 1)
            peakZ = z;
    }
    UpdateRamp(now, preview, hasBall);
    if (!hasBall)
        return;
    if (equipped == prefix + "chalk-line")
        Chalk(x, y, z, now);
    if (staticBall && !preview)
    {
        TrackTouch(x, y, z, now);
        Plasma(x, y, z, 50, now);
    }
    UpdateEffects(x, y, z, now);
}
