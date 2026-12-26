#include "Preset.h"
#include "Themes.h"
#include <string.h>
#include <assert.h>
#include <stdio.h>
int main(void){
    int preset[]={85,84,100,25,80,24,100,57,3,70};
    for(int i=0;i<10;i++){
        assert(bounded(i,NAN)==preset[i]);
        assert(bounded(i,-1)==controls[i].lo);
        assert(bounded(i,999)==controls[i].hi);
        assert(bounded(i,preset[i])==preset[i]);
    }
    for(int i=0;i<8;i++){assert(fpsFor(3,i&1,i&2,i&4)==45);assert(fpsFor(0,i&1,i&2,i&4)==(i?30:60));assert(fpsFor(1,i&1,i&2,i&4)==30);assert(fpsFor(2,i&1,i&2,i&4)==60);}
    assert(!memcmp(preset,themes[0].settings,sizeof preset));
    assert(themes[0].primary==0x09ff42 && themes[0].glyphs==0);
    for(int n=0;n<ThemeCount;n++){
        CF99Theme theme=themes[n];
        for(int i=0;i<10;i++)assert(bounded(i,theme.settings[i])==theme.settings[i]);
        assert(theme.settings[5]<=theme.settings[7] && theme.glyphs>=0 && theme.glyphs<=4);
        assert(!n||(theme.head&&theme.accent&&theme.primary));
        for(int j=0;j<n;j++)assert(strcmp(theme.name,themes[j].name));
    }
    printf("PASS: %d themes checked\n",ThemeCount);
    puts("PASS: Original 1999 and all ten control ranges");
}
