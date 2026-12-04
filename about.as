[Setting name="Ball description"
description="Shows the labeled lineup and ball descriptions."]
bool openPackFromSettings = false;

const string ballDescriptions =
    "Chalk Line leaves a trail.\n"
    "Bubble Wrap pops when you land.\n"
    "Iron Bloom sheds filings on hard bounces.\n"
    "My ShotFlix signature ball builds a little\n"
    "blue ramp and platform on big drops.\n"
    "Riso Pop has a bright halftone print.\n"
    "Jelly Mold is translucent and ribbed.\n"
    "Wood Inlay has a chevron wood pattern.\n"
    "Static Ball's arcs follow your track contact.\n"
    "Tornado has its own thunderstorm.\n"
    "Magic 8 Ball gives a new answer on a hop.";

UI::Window@ settingsLineup;

void MakePackInfo()
{
    @settingsLineup = UI::CreateWindow();
    settingsLineup.SetAnchor(.70f, .635f);
    settingsLineup.SetPivot(.5f, .5f);
    settingsLineup.SetBlocksClicks(false);
    settingsLineup.SetPadding(12, 10);
    settingsLineup.SetRowGap(7);
    settingsLineup.SetBackground(.014f, .018f, .025f, .97f);
    settingsLineup.SetCornerRadius(12);
    settingsLineup.zOrder = 900;
    settingsLineup.visible = false;
    settingsLineup.AddImage(folder + "lineup-settings.png", 390, 164);
    settingsLineup.NewRow();
    UI::Text@ settingsDetails = settingsLineup.AddText(ballDescriptions, 15);
    settingsDetails.SetColor(1, 1, 1, 1);
    settingsDetails.SetWidth(390);
    settingsLineup.NewRow();
    UI::Text@ settingsNote = settingsLineup.AddText(
        "The Home Screen uses placeholder models.\n"
        "Full effects play in Customize and in-game.\n"
        "Replays and PB ghosts use your\n"
        "selected Public skin.", 14);
    settingsNote.SetColor(1, 1, 1, 1);
    settingsNote.SetWidth(390);
}

void UpdatePackInfo()
{
    bool inManager = Plugins::ManagerShown();
    settingsLineup.visible = inManager && openPackFromSettings;
    if (!inManager && openPackFromSettings)
    {
        openPackFromSettings = false;
        Storage::Set("setting.openPackFromSettings", "false");
    }
}
