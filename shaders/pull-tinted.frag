#version 440
#extension GL_GOOGLE_include_directive : require

// The notch opening for paper in other colours.
// Build: /usr/lib/qt6/bin/qsb --glsl "100es,120,150" --hlsl 50 --msl 12 -o pull-tinted.frag.qsb pull-tinted.frag
#define TINTED
#include "pull.glsl"
