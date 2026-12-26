#include "Preset.h"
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
    puts("PASS: Original 1999 and all ten control ranges");
}
