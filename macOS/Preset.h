#include <math.h>
static const struct {const char *key,*name,*unit;int lo,initial,hi;} controls[]={
    {"speed","Rain speed","%",10,85,200},
    {"density","Density","%",20,84,165},
    {"brightness","Brightness","%",25,100,180},
    {"size","Glyph size"," px",14,25,54},
    {"glow","CRT glow","%",0,80,200},
    {"length","Shortest trail"," rows",5,24,80},
    {"mutation","Glyph changes","%",0,100,250},
    {"max","Longest trail"," rows",5,57,96},
    {"falloff","Head falloff"," rows",0,3,9},
    {"spacing","Gap variation","%",0,70,100}
};
static int bounded(int i,double v){
    return isfinite(v)?(int)round(fmin(controls[i].hi,fmax(controls[i].lo,v))):controls[i].initial;
}

static int fpsFor(int mode,int lowPower,int hot,int preview){
    if(mode==1)return 30;
    if(mode==2)return 60;
    if(mode==3)return 45;
    return lowPower||hot||preview?30:60;
}
