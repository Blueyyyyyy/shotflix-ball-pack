int stormClouds, stormFunnel, stormRain, stormLitClouds, stormBolt, stormBranches;
double stormNext, stormFlashEnd, stormScale;
double stormFromX, stormFromY, stormToX, stormToY, stormHeading;
double stormPathBegins, stormPathEnds;
bool stormFilter;

void ClearTornado()
{
    if (stormClouds != 0) Draw::Remove(stormClouds);
    if (stormFunnel != 0) Draw::Remove(stormFunnel);
    if (stormRain != 0) Draw::Remove(stormRain);
    if (stormLitClouds != 0) Draw::Remove(stormLitClouds);
    if (stormBolt != 0) Draw::Remove(stormBolt);
    if (stormBranches != 0) Draw::Remove(stormBranches);
    if (stormFilter) PostProcess::Clear();
    stormClouds = stormFunnel = stormRain = stormLitClouds = stormBolt = stormBranches = 0;
    stormNext = stormFlashEnd = stormScale = 0;
    stormToX = stormToY = 0;
    stormFilter = false;
}

void PickStormWaypoint(double now)
{
    stormFromX = stormToX;
    stormFromY = stormToY;
    double turn = 1.25 + 2.35 * PackRandom();
    stormHeading += PackRandom() < .5 ? -turn : turn;
    double distance = 17 + 8.5 * PackRandom();
    stormToX = distance * Math::cos(stormHeading);
    stormToY = distance * Math::sin(stormHeading);
    stormPathBegins = now;
    stormPathEnds = now + 1.15 + 1.0 * PackRandom();
}

void StartTornado(double now)
{
    stormClouds = Draw::Model(folder + "models/tornado-clouds.txt");
    stormFunnel = Draw::Model(folder + "models/tornado-funnel.txt");
    stormLitClouds = Draw::Model(folder + "models/tornado-flash.txt");
    Draw::Show(stormLitClouds, false);

    array<double> drops;
    for (int i = 0; i < 21; i++)
    {
        double angle = i * 2.399963;
        double radius = 21 + 7 * PackRandom();
        double x = radius * Math::cos(angle), y = radius * Math::sin(angle);
        double z = -23 + 37 * PackRandom();
        AppendSegment(drops, x, y, z, x + 1.1, y - .8, z + 4.3);
    }
    stormRain = Draw::Segments(drops, .26, .34f, .53f, .78f, false, .48f);
    stormNext = now + 1.15 + .9 * PackRandom();
    stormHeading = tau * PackRandom();
    PickStormWaypoint(now);
}

void Strike(double now)
{
    double angle = tau * PackRandom();
    double sideX = Math::cos(angle), sideY = Math::sin(angle);
    double x = sideX * 18, y = sideY * 18;
    double z = 20;
    array<double> lines, branches;
    for (int i = 0; i < 7; i++)
    {
        double spread = (i % 2 == 0 ? 1 : -1) * (2.5 + 3.6 * PackRandom());
        double endX = x + sideX * 1.0 - sideY * spread;
        double endY = y + sideY * 1.0 + sideX * spread;
        double endZ = z - (5.4 + 1.1 * PackRandom());
        AppendSegment(lines, x, y, z, endX, endY, endZ);
        if (i == 1 || i == 3 || i == 5)
        {
            double side = i == 3 ? -1 : 1;
            double forkX = endX + sideX * 4 - sideY * 4 * side;
            double forkY = endY + sideY * 4 + sideX * 4 * side;
            AppendSegment(branches, endX, endY, endZ, forkX, forkY, endZ - 5);
            AppendSegment(branches, forkX, forkY, endZ - 5, forkX - sideY * 5 * side,
                          forkY + sideX * 5 * side, endZ - 10);
        }
        x = endX;
        y = endY;
        z = endZ;
    }
    stormBolt = Draw::Segments(lines, .60, .98f, .99f, 1.f, true);
    stormBranches = Draw::Segments(branches, .48, .025f, .085f, .55f, true);
    stormFlashEnd = now + .18;
    stormNext = now + 3.2 + 3.4 * PackRandom();
    if (stormLitClouds != 0)
    {
        Draw::Show(stormClouds, false);
        Draw::Show(stormLitClouds, true);
    }
    if (!stormFilter)
    {
        PostProcess::SetWeight(0);
        stormFilter = PostProcess::Set("SceneColorTint", 1.22, 1.30, 1.45, 1);
        if (!stormFilter)
            PostProcess::Clear();
    }
}

void UpdateTornado(double x, double y, double z, double radius, double now)
{
    if (stormNext == 0)
        StartTornado(now);
    double scale = radius / 50;
    if (stormScale != scale)
    {
        Draw::Scale(stormClouds, scale);
        Draw::Scale(stormFunnel, scale);
        Draw::Scale(stormLitClouds, scale);
        Draw::Scale(stormRain, scale);
        Draw::Scale(stormBolt, scale);
        Draw::Scale(stormBranches, scale);
        stormScale = scale;
    }

    Draw::Move(stormClouds, x, y, z);
    Draw::Move(stormLitClouds, x, y, z);
    if (now >= stormPathEnds)
        PickStormWaypoint(now);
    double travel = (now - stormPathBegins) / (stormPathEnds - stormPathBegins);
    double blend = travel * travel * (3 - 2 * travel);
    Draw::Move(stormFunnel, x + scale * (stormFromX + (stormToX - stormFromX) * blend),
               y + scale * (stormFromY + (stormToY - stormFromY) * blend), z);
    Draw::Turn(stormFunnel, 0, now * 245, 0);
    double rainPhase = now * 3.2;
    Draw::Move(stormRain, x, y, z - scale * 8 * (rainPhase - Math::floor(rainPhase)));

    if (now >= stormNext)
    {
        Strike(now);
        Draw::Scale(stormBolt, scale);
        Draw::Scale(stormBranches, scale);
    }
    if (stormFlashEnd == 0)
        return;
    double light = (stormFlashEnd - now) / .18;
    if (light > 0)
    {
        Draw::Move(stormBolt, x, y, z);
        Draw::Move(stormBranches, x, y, z);
        Draw::Glow(stormBolt, .98f, .99f, 1.f, float(1 + 4 * light * light));
        Draw::Glow(stormBranches, .025f, .085f, .55f, float(.38 + 1.3 * light * light));
        if (stormFilter) PostProcess::SetWeight(.61 * light * light);
    }
    else
    {
        Draw::Remove(stormBolt);
        Draw::Remove(stormBranches);
        stormBolt = stormBranches = 0;
        stormFlashEnd = 0;
        Draw::Show(stormLitClouds, false);
        Draw::Show(stormClouds, true);
        if (stormFilter) PostProcess::SetWeight(0);
    }
}
