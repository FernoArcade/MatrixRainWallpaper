// FernoArcade • CODEFALL // 99. Stable indices are stored in preferences.
typedef struct {
    const char *name,*note;
    unsigned primary,accent,head;
    int glyphs;
    int settings[10]; // speed, density, brightness, size, glow, min, churn, max, fade, jitter
} CF99Theme;
static const CF99Theme themes[]={
    {"Original 1999","Green phosphor and white-mint leaders.",0x09ff42,0,0,0,{85,84,100,25,80,24,100,57,3,70}},
    {"Neon District","Sulfur yellow cuts through a wall of cyan signage.",0xffed12,0x00dfff,0xfffc91,0,{113,103,101,26,89,19,134,47,2,83}},
    {"Market After Dark","Pink and turquoise signs overlap in the rain.",0xff388e,0x02fce1,0xffd3ef,1,{91,115,98,30,112,15,110,46,4,91}},
    {"Badlands Dusk","Copper dust, distant blue lights and wide gaps.",0xff8537,0x5486ce,0xffeac3,2,{58,55,93,28,64,12,47,39,5,92}},
    {"Synthwave","Electric blue melts into hot magenta.",0xff26cd,0x355aff,0xffd4fa,0,{88,78,105,26,116,22,83,59,5,59}},
    {"Black ICE","Short bursts of crimson hexadecimal code.",0xf51a38,0x750029,0xffbeb6,4,{138,75,113,24,68,9,204,35,1,100}},
    {"Ghost Protocol","Cold white trails dissolve into pale cyan.",0xc0eeff,0x44bfe8,0xffffff,3,{64,60,82,24,87,31,52,68,7,52}},
    {"Night Drive","Pacific Run at sunset • violet shadows and orange light.",0xff6a29,0x8838eb,0xffde8c,0,{83,71,102,28,95,20,75,52,4,76}},
    {"Phosphor","Amber ASCII on a dark terminal.",0xffad29,0xc8600e,0xffe8ad,2,{75,79,90,25,79,17,92,48,2,69}},
    {"Last Transmission","In memory of Kavinsky • red taillights in midnight blue.",0xff2035,0x244dc9,0xff9768,0,{68,61,103,27,122,36,45,79,8,45}}
};
enum { ThemeCount=sizeof(themes)/sizeof(themes[0]) };
