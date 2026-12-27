const array<string> colorIds = {"", "red", "orange", "yellow", "lime", "mint",
                                "cyan", "blue", "indigo", "purple", "pink", "pearl", "smoke"};
const array<string> colorNames = {"Custom / original", "Cherry red", "Tangerine", "Lemon",
                                  "Lime", "Mint", "Ice blue", "Royal blue", "Indigo",
                                  "Violet", "Hot pink", "Pearl", "Smoke"};
const string staticTintDefault = "Smoky purple / custom";

[Setting hidden choices="Smoky purple / custom|Cherry red|Tangerine|Lemon|Lime|Mint|Ice blue|Royal blue|Indigo|Violet|Hot pink|Pearl|Smoke"]
string staticGlassTint = staticTintDefault;

UI::Window@ colorWindow;
UI::Text@ colorTitle;
UI::Dropdown@ colorMenu;
UI::Button@ rampPreview;
string shownSkin;
bool showingGlassColors;
string activeTint;
int tintShape;
double tintScale;
double jellyX, jellyY, jellyZ, jellyW = 1;

string ColorSkin(const string &in selected)
{
    if (selected == prefix + "jelly-mold")
        return "jelly-mold";
    if (selected == prefix + "bubble-wrap")
        return "bubble-wrap";
    if (selected == prefix + "static-ball")
        return "static-ball";
    return "";
}

int SavedColor(const string &in skin)
{
    int index = colorIds.find(Storage::Get(skin + "-color", ""));
    return index > 0 ? index : 0;
}

void SaveColor(const string &in skin, int color)
{
    Storage::Set(skin + "-color", colorIds[color]);
}

void ClearTint()
{
    if (tintShape != 0)
        Draw::Remove(tintShape);
    tintShape = 0;
    activeTint = "";
    tintScale = 0;
}

void RollJelly(double dx, double dy)
{
    double distance = Math::sqrt(dx * dx + dy * dy);
    if (distance > .01)
    {
        double half = distance / 100;
        double sinHalf = Math::sin(half) / distance;
        double rx = -dy * sinHalf, ry = dx * sinHalf, rw = Math::cos(half);
        double x = rw * jellyX + rx * jellyW + ry * jellyZ;
        double y = rw * jellyY + ry * jellyW - rx * jellyZ;
        double z = rw * jellyZ + rx * jellyY - ry * jellyX;
        double w = rw * jellyW - rx * jellyX - ry * jellyY;
        double length = Math::sqrt(x*x + y*y + z*z + w*w);
        jellyX = x / length;
        jellyY = y / length;
        jellyZ = z / length;
        jellyW = w / length;
    }
    double pitch = 2 * (jellyW * jellyY - jellyZ * jellyX);
    double yaw = Math::atan2(2 * (jellyW * jellyZ + jellyX * jellyY), 1 - 2 * (jellyY*jellyY + jellyZ*jellyZ));
    double roll = Math::atan2(2 * (jellyW * jellyX + jellyY * jellyZ), 1 - 2 * (jellyX*jellyX + jellyY*jellyY));
    Draw::Turn(tintShape, -degrees * Math::asin(pitch > 1 ? 1 : (pitch < -1 ? -1 : pitch)), yaw * degrees, -roll * degrees);
}

void UpdateTint(const string &in selected, double x, double y, double z, double radius,
                bool preview, double now, double dx = 0, double dy = 0)
{
    string skin = ColorSkin(selected);
    if (skin == "")
    {
        ClearTint();
        return;
    }

    int color = SavedColor(skin);
    string tint = color == 0 ? skin : skin + "-" + colorIds[color];
    if (activeTint != tint)
    {
        ClearTint();
        tintShape = Draw::Model(folder + "models/tints/" + tint + ".txt");
        activeTint = tint;
    }
    if (tintShape == 0)
        return;
    double scale = radius / 50;
    if (tintScale != scale)
    {
        Draw::Scale(tintShape, scale);
        tintScale = scale;
    }
    Draw::Move(tintShape, x, y, z);
    if (skin == "jelly-mold")
    {
        if (preview)
            Draw::Turn(tintShape, 19, 0, -13);
        else
            RollJelly(dx, dy);
    }
}

void FillColorMenu(bool glass)
{
    colorMenu.ClearOptions();
    colorMenu.AddOption(glass ? staticTintDefault : colorNames[0]);
    for (uint i = 1; i < colorNames.length(); i++)
        colorMenu.AddOption(colorNames[i]);
    showingGlassColors = glass;
}

void MakeColorMenu()
{
    int legacyColor = colorNames.find(staticGlassTint);
    if (legacyColor > 0 && Storage::Get("static-ball-color", "unset") == "unset")
        SaveColor("static-ball", legacyColor);

    @colorWindow = UI::CreateWindow();
    colorWindow.SetAnchor(.74f, .32f);
    colorWindow.SetPivot(0, 0);
    colorWindow.SetBlocksClicks(true);
    colorWindow.SetBackground(.026f, .034f, .051f, .92f);
    @colorTitle = colorWindow.AddText("Ball color", 18);
    colorWindow.NewRow();
    @colorMenu = colorWindow.AddDropdown(208);
    FillColorMenu(false);
    @rampPreview = colorWindow.AddButton("Preview landing ramp");
    colorWindow.visible = false;
}

bool UpdateColorMenu(const string &in selected, bool preview)
{
    string skin = preview ? ColorSkin(selected) : "";
    bool shotflix = preview && selected == prefix + "shotflix";
    colorWindow.visible = skin != "" || shotflix;
    rampPreview.visible = shotflix;
    colorTitle.visible = skin != "";
    colorMenu.visible = skin != "";
    if (skin == "")
    {
        shownSkin = "";
        return shotflix && rampPreview.Clicked();
    }
    if (shownSkin != skin)
    {
        bool glass = skin == "static-ball";
        if (glass != showingGlassColors)
            FillColorMenu(glass);
        if (glass)
            colorTitle.text = "Static Ball glass tint";
        else
            colorTitle.text = skin == "jelly-mold" ? "Jelly Mold color" : "Bubble Wrap color";
        colorMenu.selected = SavedColor(skin);
        shownSkin = skin;
    }
    if (colorMenu.Changed())
    {
        int color = colorMenu.selected;
        if (color >= 0 && color < int(colorIds.length()))
            SaveColor(skin, color);
    }
    else if (colorMenu.selected != SavedColor(skin))
        colorMenu.selected = SavedColor(skin);
    return false;
}
