#version 440
layout(location=0) in vec2 qt_TexCoord0;
layout(location=0) out vec4 fragColor;
layout(std140,binding=0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float phase;
    float corner;
    vec2 extent;
    vec4 tint;
    vec4 accent;
    float mode;
    float frost;
} u;

// Keep the moving halo below Hyprland's 0.08 blur cutoff outside
// the rounded card. Always use the physical edge, even for wavy modes.
float edgeAlpha(float alpha, float distanceToCard) {
    float halo = 0.068 * (1.0 - exp2(-8.0 * alpha));
    float outside = smoothstep(-1.0, 0.0, distanceToCard);
    return mix(alpha, halo, u.frost * outside) * u.qt_Opacity;
}

void main() {
    vec2 p = (qt_TexCoord0-0.5)*u.extent;
    vec2 side = 0.5*u.extent-vec2(18.0+u.corner);
    vec2 q = abs(p)-side;
    float d = length(max(q,0.0))+min(max(q.x,q.y),0.0)-u.corner;
    float edge = d;
    if (d < -5.0 || d > 17.0) discard;
    float quadrant = side.x+side.y+1.57079633*u.corner;
    float s = q.x <= 0.0 ? abs(p.x) : q.y <= 0.0 ? quadrant-abs(p.y)
        : side.x+u.corner*atan(q.x,q.y);
    if (p.y>0.0) s = 2.0*quadrant-s;
    if (p.x<0.0) s = 4.0*quadrant-s;

    float turn = s/(4.0*quadrant);
    float wave = 0.5+0.5*cos(6.2831853*(turn*3.0-u.phase*2.0));
    vec3 a = clamp(u.tint.rgb*1.9-0.85,0.0,1.0);
    vec3 b = clamp(u.accent.rgb*1.9-0.85,0.0,1.0);
    vec3 color = mix(a,b,wave);
    float glow = exp2(-0.035*d*d)*(0.13+0.19*wave);
    float rim = exp2(-1.7*(d+0.65)*(d+0.65))*(0.28+0.48*wave);
    if (u.mode > 6.5) {
        float angle = 6.2831853 * turn;
        float time = 6.2831853 * u.phase;
        float shine;
        if (u.mode < 7.5) {
            // Two overlapping ribbons drift in opposite directions.
            float silk = sin(3.0*angle - time + 0.8*sin(2.0*angle + time));
            color = mix(u.tint.rgb, u.accent.rgb, 0.5 + 0.5*silk);
            shine = 0.42 + 0.58*pow(0.5 + 0.5*cos(2.0*angle + time), 3.0);
        } else if (u.mode < 8.5) {
            // Twin highlights sweep from the top centre to the lower corners.
            float delta = abs(2.0*turn - 1.0) - (0.5 + 0.5*cos(time));
            shine = 0.18 + 0.82*exp2(-360.0*delta*delta);
            color = mix(u.tint.rgb, u.accent.rgb, smoothstep(-0.15,0.15,delta));
        } else if (u.mode < 9.5) {
            float steps = max(1.0, floor(4.0*quadrant/18.0));
            float mark = abs(fract(steps*turn - 12.0*u.phase)-0.5);
            float beat = 0.5 + 0.5*cos(5.0*angle - 2.0*time);
            shine = (1.0-smoothstep(0.29,0.39,mark))*(0.26 + 0.74*beat);
            color = mix(u.tint.rgb,u.accent.rgb,beat);
        } else if (u.mode < 10.5) {
            // A bright crescent passes through a dim violet halo.
            float arc = pow(0.5 + 0.5*cos(angle-time), 12.0);
            shine = 0.16 + 0.84*arc;
            color = mix(vec3(0.46,0.32,0.96),vec3(0.72,1.0,0.96),arc);
        } else {
            // Four glints race along a continuous spectrum.
            color = 0.67 + 0.33*cos(angle - time + vec3(0.0,2.1,4.2));
            shine = 0.5 + 0.5*pow(0.5 + 0.5*cos(4.0*angle + 3.0*time), 8.0);
        }
        color = mix(color,vec3(1.0),0.18*shine);
        float line = exp2(-0.58*(edge+1.65)*(edge+1.65));
        float halo = exp2(-0.055*edge*edge)*smoothstep(-5.0,-2.0,edge);
        float alpha = edgeAlpha(min(1.0,shine*(1.25*line+0.54*halo)),edge);
        fragColor = vec4(mix(color,vec3(1.0),0.2*shine)*alpha,alpha);
        return;
    }
    if (u.mode > 5.5) {
        // Each section has its own floating light, lifetime and drift.
        float cells = max(8.0, floor(4.0*quadrant/44.0));
        float cell = floor(turn*cells);
        float seed = fract(sin(cell*73.13+4.71)*1734.57);
        float age = fract(u.phase*(1.0+floor(3.0*seed))+seed);
        float fade = sin(3.14159265*age);
        float x = (fract(turn*cells)-0.5)*44.0 + 7.0*sin(6.2831853*(age+seed));
        float y = d - mix(1.0 + age*12.0, -0.5 - age*3.0, u.frost);
        float r2 = x*x+y*y;
        float spark = exp2(-0.53*r2) + 0.36*exp2(-0.036*r2);
        float opacity = edgeAlpha(min(1.0,spark*fade*fade)*smoothstep(-5.0,-3.5,d), edge);
        fragColor = vec4(mix(mix(a,b,seed),vec3(1.0),0.58*fade)*opacity,opacity);
        return;
    }
    if (u.mode > 0.5) {
        float beam;
        if (u.mode < 1.5) {
            // Opposing horizontal sweeps with a segmented track.
            float pos = 0.5 + 0.5*cos(6.2831853*u.phase);
            float t = 0.5 + sign(p.y)*p.x/u.extent.x;
            float track = smoothstep(side.y+0.4*u.corner,side.y+u.corner,abs(p.y));
            beam = track*exp2(-85.0*(t-pos)*(t-pos))
                 * (0.42+0.58*smoothstep(0.05,0.24,fract(p.x/10.0)));
            color = mix(a,b,t);
        } else if (u.mode < 2.5) {
            float beat = 0.5+0.5*cos(6.2831853*u.phase);
            beam = 0.14+0.86*beat*beat;
            color = mix(a,b,beat);
        } else if (u.mode > 4.5) {
            float swell = sin(6.2831853*(turn*4.0-u.phase));
            float ribbon = d+0.8+2.4*swell;
            beam = 0.22+0.72*exp2(-0.7*ribbon*ribbon);
            d = ribbon;
            color = mix(a,b,0.5+0.5*swell);
        } else if (u.mode > 3.5) {
            float count = max(12.0, floor(4.0*quadrant/13.0));
            float spot = (fract(turn*count-4.0*u.phase+0.5)-0.5)*13.0;
            float chase = 0.5+0.5*cos(6.2831853*(turn*3.0-u.phase));
            beam = exp2(-0.38*spot*spot)*(0.28+0.72*chase);
            color = mix(a,b,chase);
        } else {
            float tail = fract(2.0*(turn-u.phase));
            beam = exp2(-12.0*tail);
            color = mix(a,b,0.5+0.5*cos(6.2831853*(turn-u.phase)));
        }
        float intensity = edgeAlpha(min(1.0,beam*(exp2(-0.65*(d+1.0)*(d+1.0))
                          +0.44*exp2(-0.035*d*d)))*smoothstep(-5.0,-3.0,edge), edge);
        fragColor = vec4(mix(color,vec3(1.0),0.38*beam)*intensity,intensity);
        return;
    }
    float trail = 0.0;
    float light = 0.0;
    // Three staggered points, with tapered tails and a soft four-point glint.
    for (int i=0;i<3;++i) {
        float offset = float(i)/3.0;
        float x = (fract(turn+u.phase+offset+0.5)-0.5)*4.0*quadrant;
        float bob = sin(6.2831853*(u.phase*3.0+offset));
        float y = d - mix(2.7 + 1.6*bob, -1.6 + 0.6*bob, u.frost);
        float pulse = 0.65+0.35*sin(6.2831853*(u.phase*5.0+offset));
        trail += exp2(-abs(x)*0.017-y*y*0.85)*smoothstep(-4.0,1.0,x);
        light += pulse*(exp2(-0.19*(x*x+y*y))+
            exp2(-0.028*x*x-2.8*y*y)+exp2(-2.8*x*x-0.09*y*y));
    }
    float alpha = min(1.0,glow+rim+0.69*trail+light);
    alpha *= smoothstep(-5.0,-3.0,d)*(1.0-smoothstep(13.0,17.0,d));
    alpha = edgeAlpha(alpha, edge);
    fragColor = vec4(mix(color,vec3(1.0),min(1.0,light+0.25*trail))*alpha,alpha);
}
