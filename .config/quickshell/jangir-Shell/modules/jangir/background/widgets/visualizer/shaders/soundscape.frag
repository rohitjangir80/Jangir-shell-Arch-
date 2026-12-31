#version 440
layout(location=0) in vec2 qt_TexCoord0;
layout(location=0) out vec4 fragColor;
layout(std140, binding=0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;
    float bass;
    float fade;
    vec2 resolution;
    float bandCount;
#if defined(SPARKS) || defined(BOKEH) || defined(GLOW)
#define PARTICLES
    float particleFade;
#else
    float hasCover;
#endif
    vec4 color1, color2, color3;
    vec4 b0,b1,b2,b3,b4,b5,b6,b7,b8,b9,b10,b11,b12;
    vec4 p0,p1,p2,p3,p4,p5,p6,p7,p8,p9,p10,p11,p12;
#ifdef GLOW
    float starFadeVariation;
    float starMode;
#endif
#ifdef PARTICLES
    float particleSize;
#endif
} u;

float sampleBand(int i, bool peak) {
    i = clamp(i, 0, max(0, int(u.bandCount)-1));
    int k = i / 4;
    vec4 v = k == 0 ? u.b0 : k == 1 ? u.b1 : k == 2 ? u.b2 :
             k == 3 ? u.b3 : k == 4 ? u.b4 : k == 5 ? u.b5 :
             k == 6 ? u.b6 : k == 7 ? u.b7 : k == 8 ? u.b8 :
             k == 9 ? u.b9 : k == 10 ? u.b10 : k == 11 ? u.b11 : u.b12;
    if (peak) {
    v = k == 0 ? u.p0 : k == 1 ? u.p1 : k == 2 ? u.p2 :
             k == 3 ? u.p3 : k == 4 ? u.p4 : k == 5 ? u.p5 :
             k == 6 ? u.p6 : k == 7 ? u.p7 : k == 8 ? u.p8 :
             k == 9 ? u.p9 : k == 10 ? u.p10 : k == 11 ? u.p11 : u.p12;
    }
    return v[i - k*4];
}

// Cubic B-spline interpolation keeps neighboring tips on a smooth contour.
float spectrum(float x, bool peak) {
    int i = int(floor(x));
    float f = fract(x), g = 1.0-f;
    vec4 w = vec4(g*g*g, 4.0-6.0*f*f+3.0*f*f*f,
                  4.0-6.0*g*g+3.0*g*g*g, f*f*f);
    return dot(w, vec4(sampleBand(i-1, peak), sampleBand(i, peak), sampleBand(i+1, peak), sampleBand(i+2, peak))) / 6.0;
}

// Compile one variant per effect with qsb --qt6 -D SILK, SKYLINE, TIDE, SPARKS, BOKEH, GLOW, VEIL, GRID or ECLIPSE.
float hash(float v) { return fract(sin(v*91.27+17.13)*12983.31); }
void main() {
    float x = qt_TexCoord0.x;
    float y = 1.0-qt_TexCoord0.y;
    float H = u.resolution.y;
    float X = x*u.resolution.x;
    float t = u.time;
    float edge = smoothstep(0.,0.115,min(x,1.-x));
    float n = max(1.,u.bandCount-1.);
    float beat = clamp(u.bass,0.,1.);
    vec3 a = mix(u.color1.rgb,u.color2.rgb,0.5+0.5*cos(6.283*x));
    vec3 b = mix(u.color3.rgb,u.color1.rgb,0.5+0.5*sin(9.*x+t*0.55));
    vec3 rgb = vec3(0.);
    float alpha = 0.;
#ifdef VEIL
    float level = sqrt(max(0.,spectrum(x*n,false)));
    for(int i=0;i<2;i++) {
        float f = float(i);
        float phase = x*15.+f*4.+t*0.47;
        float fold = sin(phase)+0.38*sin(2.7*phase-t);
        float h = y-0.17-0.12*f-0.075*fold-0.12*level;
        float strand = X*0.36+fold*7.+t+2.*h;
        float rays = 0.65+0.22*cos(strand)+0.13*cos(2.47*strand);
        float curtain = rays*exp2(-max(0.,h)*(6.-3.*level))*smoothstep(-0.025,0.04,h);
        float rim = exp2(-abs(h)*68.);
        float k = (0.8*curtain+0.48*rim)*(1.-smoothstep(0.62,1.,y));
        vec3 tint = mix(mix(a,vec3(0.12,1.,0.72),0.48),mix(b,vec3(0.63,0.26,1.),0.55),clamp(2.*h+f*0.3,0.,1.));
        rgb += tint*k*(1.-alpha);
        alpha += k*(1.-alpha);
    }
#elif defined(GRID)
    float level = sqrt(max(0.,spectrum(x*n,false)));
    float depth = 0.64-y+0.13*level;
    float z = max(0.08,depth);
    vec2 uv = vec2((X-u.resolution.x*0.5)/H*1.45,1.1)/z;
    uv.y += t*0.92;
    vec2 dist = abs(fract(uv+0.5)-0.5)/max(fwidth(uv),vec2(0.001));
    float wire = min(dist.x,dist.y);
    float horizon = exp2(-abs(depth)*21.);
    float lines = (exp2(-wire*wire*1.6)+0.25*exp2(-wire*0.45))*smoothstep(0.075,0.28,depth);
    alpha = clamp(0.72*horizon+lines*(0.64+0.32*beat),0.,1.);
    rgb = mix(mix(b,vec3(0.96,0.19,0.7),0.54),a,smoothstep(0.,0.62,y))*alpha;
#elif defined(ECLIPSE)
    vec2 q = vec2((X-u.resolution.x*0.5)/H,y-0.46);
    float angle = atan(q.y,q.x);
    float level = sqrt(max(0.,spectrum((0.5+0.5*cos(angle-t*0.2))*n,false)));
    float radius = 0.245+0.045*beat;
    float d = length(q)-radius;
    float corona = exp2(-max(0.,d)/(0.023+0.115*level));
    float rim = exp2(-abs(d)*H*0.53);
    float flare = pow(max(0.,cos(angle-t*0.61)),18.);
    float halo = (corona*(0.47+0.48*flare)+rim)*smoothstep(-0.012,0.,d);
    float beam = exp2(-abs(q.y)*H*0.17-abs(q.x)*0.95)*(0.4+beat);
    float light = clamp(halo+beam*smoothstep(0.,0.03,d),0.,1.)*smoothstep(0.,0.1,min(y,1.-y));
    vec3 tint = mix(a,b,0.5+0.5*sin(angle+t*0.4));
    alpha = max(light,0.84*(1.-smoothstep(-0.01,0.,d)));
    rgb = mix(tint,vec3(1.),min(1.,rim+flare*0.5))*light;
#elif defined(SILK)
    float level = sqrt(max(0.,spectrum(x*n,false)));
    float amp = (0.055+0.32*level+0.035*beat)*edge;
    float mid = 0.32 + 0.065*sin(x*10.-t*0.8);
    for(int i=0;i<5;i++) {
        float f = float(i)/4.;
        float phase = 12.*x - t*1.06 + f*3.6;
        float wave = 0.64*sin(phase)+0.22*cos(phase*1.93+t*0.6)+0.14*sin(x*29.+t+f);
        float d = (y-mid-amp*wave)*H;
        float stroke = exp2(-d*d*0.74);
        float mist = exp2(-abs(d)*0.092);
        float ribbon = smoothstep(0.,2.,-d)*exp2(-abs(d)*0.035);
        float k = (0.76*stroke+0.14*mist+0.15*ribbon)*(0.7+0.3*cos(f*6.28));
        vec3 tint = mix(a,b,f);
        rgb += k*mix(tint,vec3(1.),0.24*stroke)*(1.-alpha);
        alpha += k*(1.-alpha);
    }
#elif defined(SKYLINE)
    float pitch = 14.;
    float id = floor(X/pitch);
    float uv = (id+0.5)*pitch/u.resolution.x;
    float pos = uv*n;
    float level = sqrt(max(0.,spectrum(pos,false)));
    float held = sqrt(max(0.,spectrum(pos,true)));
    float py = y*H-9.;
    float row = floor(py/7.);
    float count = floor(1.+level*H*0.106);
    float cap = max(count+1.,floor(2.+held*H*0.114));
    vec2 q = abs(vec2(mod(X,pitch)-7.,mod(py,7.)-3.5))-vec2(3.8,0.65);
    float cell = 1.-smoothstep(1.1,2.1,length(max(q,0.)));
    float glow = 0.16*exp2(-abs(py-count*7.)*0.074);
    float lit = row>=0. && row<count ? cell : 0.;
    float peak = row==cap ? cell : 0.;
    vec3 tint = mix(a,b,clamp(row/max(count,1.),0.,1.));
    alpha = clamp(glow+lit*0.87+peak*0.91,0.,1.);
    rgb = mix(tint,vec3(1.),0.56*peak)*alpha;
#elif defined(PARTICLES)
    float level = sqrt(max(0.,spectrum(x*n,false)));
    // Reserve headroom for the full slider range, even during bass peaks.
    float start = clamp(u.particleFade,0.05,0.75);
    float endHeight = start+0.055;
    float base = (0.13 + 0.33*level + 0.028*sin(23.*x+t))
               * min(1.,(0.99-endHeight)/0.49);
#ifdef GLOW
    // Extra canvas above the widget keeps the original baseline and pixel scale.
    y *= 1.6;
    H /= 1.6;
    float spread = clamp(u.starFadeVariation,0.,1.);
#endif
    // Fireflies and Stardust share the same audio-reactive line.
    float d = abs(y-base)*H;
    alpha = 0.15*exp2(-d*0.052)+0.46*exp2(-d*d*0.86);
    rgb = a*alpha;
#ifdef GLOW
    {
#else
    float visibility = 1.-smoothstep(start,endHeight,y-base);
    if (visibility > 0.) {
#endif
        for(int i=0;i<5;i++) {
            float f = float(i);
#ifdef BOKEH
            float pitch = 38.+f*14.;
            float speed = 0.55;
#elif defined(SPARKS)
            float pitch = 16.+f*7.;
            float speed = 1.65;
#else
            float pitch = 14.+f*7.;
            float speed = 1.;
#endif
            float along = X+f*83.+5.*sin(t*0.71+f*3.);
            float seed = floor(along/pitch)+f*147.;
            float cycle = hash(seed)+t*speed*(0.11+hash(seed+8.)*0.19);
            float age = fract(cycle);
            float dx = mod(along,pitch)-pitch*0.5;
#ifdef GLOW
            // Each ascent has a stable, independent apex and fade duration.
            float id = seed*1.37+floor(cycle)*17.91;
            float apex = (start+0.055)*mix(1.,mix(0.28,1.44,hash(id)),spread);
            float rise = mix(-0.025,apex,age);
            float fadeStart = mix(0.60,0.83,hash(id+3.71));
            float particleVisibility = 1.-smoothstep(fadeStart,1.,age);
#else
            float rise = mix(-0.025,endHeight+0.055,age);
            float particleVisibility = visibility;
#endif
            float dy = (y-base-rise)*H;
#ifdef GLOW
            float drift = 1.-u.starMode;
            float phase = 6.283*hash(seed+23.);
            dx += drift*1.6*sin(phase+t*1.35);
            dy += drift*2.4*cos(phase+t*0.95);
#endif
            float scale = max(0.5,u.particleSize);
            dx /= scale;
            dy /= scale;
            float r2 = dx*dx+dy*dy;
            float pulse = smoothstep(0.,0.085,age)*particleVisibility;
#ifdef SPARKS
            float tail = max(0.,-dy);
            float streak = dx+0.21*tail;
            float light = exp2(-streak*streak-max(dy,0.)*0.65-tail*(0.15-0.06*beat))
                        + 0.21*exp2(-r2*0.04);
#elif defined(BOKEH)
            float radius = 3.+8.*hash(seed+4.)+2.*beat;
            float ring = abs(sqrt(r2)-radius);
            float light = 0.48*exp2(-ring*ring*0.5)+0.32*exp2(-r2/(radius*radius));
#elif defined(GLOW)
            float starPhase = t*(2.4+3.2*hash(seed+5.))+seed;
            float twinkle = pow(0.5+0.5*sin(starPhase),4.);
            float size = 0.65+0.60*hash(id+2.)+0.16*beat;
            float starR2 = r2/(size*size);
            float rays = exp2(-min(dx*dx,dy*dy)*2.-starR2*0.055);
            float star = exp2(-starR2*0.65)+twinkle*(rays+0.28*exp2(-starR2*0.036));
            float flicker = 0.5+0.5*sin(phase+t*(1.8+1.6*hash(seed+9.)));
            float radius = 0.85+0.95*hash(seed+4.)+0.25*beat;
            float core = exp2(-r2/(radius*radius));
            float halo = exp2(-r2*0.052);
            float firefly = (core+halo*(0.18+0.16*flicker))*(0.58+0.55*flicker);
            float light = mix(firefly,star,u.starMode);
#endif
            // Fade enlarged halos before the neighboring particle cell.
            pulse *= 1.-smoothstep(0.36,0.5,abs(mod(along,pitch)/pitch-0.5));
            float k = min(1.,light*pulse*(0.73+0.47*level+beat));
            vec3 tint = mix(a,b,hash(seed));
#ifdef GLOW
            tint = mix(tint,vec3(1.,0.93,0.64),0.36*core*drift);
#endif
            rgb += mix(tint,vec3(1.),0.54*k)*k*(1.-alpha);
            alpha += k*(1.-alpha);
        }
    }
#ifdef GLOW
    // Only feather residual halo pixels beyond the highest possible apex.
    edge *= 1.-smoothstep(1.53,1.6,y);
#endif
#elif defined(TIDE)
    // Let the upper contours linger at the peaks as the lower ones recede.
    float live = sqrt(clamp(spectrum(x*n,false),0.,1.));
    float held = sqrt(clamp(spectrum(x*n,true),0.,1.));
    for (int i=0;i<8;i++) {
        float f = float(i)/7.;
        float swell = sin(13.*x-t+f*2.) + 0.4*cos(24.*x+t*0.7-f);
        float crest = 0.06 + f*0.18 + (0.14+0.42*f)*mix(live,held,f)
                    + (0.025+0.035*beat)*swell;
        float d = abs(y-crest)*H;
        float line = 1.-smoothstep(0.3,1.65,d);
        float k = (0.72*line+0.22*exp2(-0.19*d))*(0.42+0.58*f);
        rgb += mix(mix(a,b,f),vec3(1.),0.35*f*line)*k*(1.-alpha);
        alpha += k*(1.-alpha);
    }
#endif
    fragColor = vec4(rgb,alpha)*edge*u.fade*u.qt_Opacity;
}
