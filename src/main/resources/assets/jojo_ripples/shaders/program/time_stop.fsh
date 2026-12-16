#version 150
#define PI 3.1415926538

uniform sampler2D DiffuseSampler;
uniform sampler2D MaskSampler;

in vec2 texCoord;
out vec4 fragColor;

uniform vec2 InSize;

uniform float TSEffectLength;
uniform float TSTicks;
uniform float TSLength;
uniform vec2 CenterScreenCoord;
uniform float FadeInLength;

uniform vec3 Gray;
uniform vec3 RedMatrix;
uniform vec3 GreenMatrix;
uniform vec3 BlueMatrix;
uniform vec3 Offset;
uniform vec3 ColorScale;
uniform float Saturation;

vec3 desaturate(vec3 rgb) {
    float saturation = Saturation;
    float fadeIn = 1.0;
    float timeLeft = TSLength - TSTicks;
    if (FadeInLength > 0.0 && timeLeft < FadeInLength) {
        fadeIn = max(timeLeft, 0.0) / FadeInLength;
        saturation = 1.0 - fadeIn * (1.0 - saturation);
    }

    float RedValue = dot(rgb, mix(vec3(1.0, 0.0, 0.0), RedMatrix, fadeIn));
    float GreenValue = dot(rgb, mix(vec3(0.0, 1.0, 0.0), GreenMatrix, fadeIn));
    float BlueValue = dot(rgb, mix(vec3(0.0, 0.0, 1.0), BlueMatrix, fadeIn));
    vec3 OutColor = vec3(RedValue, GreenValue, BlueValue);

    OutColor = (OutColor * ColorScale) + Offset * fadeIn;

    float Luma = dot(OutColor, Gray);
    vec3 Chroma = OutColor - Luma;
    OutColor = (Chroma * saturation) + Luma;

    return OutColor;
}

vec3 applyTimeStopMask(vec3 rgb, float maskAlpha) {
    // Отсекаем полупрозрачные послеобразы и шлейфы кулаков во время барража (даже при наложении),
    // но сохраняем 100% цвета для игрока, рук от 1-го лица и самого стенда (alpha >= 0.88)
    float maskWeight = smoothstep(0.88, 0.98, maskAlpha);
    return mix(desaturate(rgb), rgb, maskWeight);
}

void main() {
    vec3 rgb = texture(DiffuseSampler, texCoord).rgb;
    float maskAlpha = texture(MaskSampler, texCoord).a;

    if (TSEffectLength > 0.0) {
        float TSEffectTiming = TSTicks / TSEffectLength;
        if (TSLength < 0.0 || TSEffectTiming <= 0.0) {
            fragColor = vec4(rgb, 1.0);
        }
        else if (TSLength >= 100.0 && TSEffectTiming < 1.0) {
            float sizeMax = max(InSize.x, InSize.y) * 2.0;
            vec2 sizeCorr = InSize / sizeMax;
            vec2 texCoordCorr = texCoord * sizeCorr;
            vec2 centerCoord = CenterScreenCoord * sizeCorr;

            float maxRadius = max(
                max(distance(centerCoord, vec2(0.0, 0.0)), distance(centerCoord, vec2(sizeCorr.x, 0.0))),
                max(distance(centerCoord, vec2(0.0, sizeCorr.y)), distance(centerCoord, sizeCorr))
            ) * 1.35;

            float effectRadiusWorld;
            if (TSEffectTiming < 0.18) {
                effectRadiusWorld = maxRadius * (TSEffectTiming / 0.18);
            }
            else if (TSEffectTiming < 0.91) {
                effectRadiusWorld = maxRadius;
            }
            else {
                effectRadiusWorld = maxRadius * ((1.0 - TSEffectTiming) / 0.09);
            }

            float distFromCenter = distance(texCoordCorr, centerCoord);
            if (distFromCenter < effectRadiusWorld) {
                float edgeRatio = distFromCenter / effectRadiusWorld;

                float shakeStrength = 0.012 * (1.0 - TSEffectTiming * 0.7);
                vec2 shakeOffset = vec2(
                    sin(TSTicks * 2.7) * cos(TSTicks * 1.3),
                    cos(TSTicks * 3.1) * sin(TSTicks * 1.7)
                ) * shakeStrength;

                float distortionAmount = 0.45;
                float ripple = sin(distFromCenter * 42.0 - TSTicks * 1.4) * 0.025 * (1.0 - edgeRatio);
                float f = 1.0 - distortionAmount * edgeRatio + ripple;

                vec2 baseCoord = CenterScreenCoord + (texCoordCorr - centerCoord) * f / sizeCorr + shakeOffset;

                vec2 dirFromCenter = normalize(texCoord - CenterScreenCoord + vec2(0.0001));
                float chromaShift = 0.006 * (0.4 + edgeRatio * 0.6);

                float r = texture(DiffuseSampler, clamp(baseCoord + dirFromCenter * chromaShift, 0.001, 0.999)).r;
                float g = texture(DiffuseSampler, clamp(baseCoord, 0.001, 0.999)).g;
                float b = texture(DiffuseSampler, clamp(baseCoord - dirFromCenter * chromaShift, 0.001, 0.999)).b;
                vec3 rgbNew = vec3(r, g, b);

                vec3 invertedColor = 1.0 - rgbNew;
                float rimGlow = smoothstep(0.78, 1.0, edgeRatio) * 0.30;
                invertedColor = mix(invertedColor, vec3(0.45, 0.80, 1.0), rimGlow);

                fragColor = vec4(invertedColor, 1.0);
            }
            else {
                if (TSEffectTiming < 0.18) {
                    fragColor = vec4(rgb, 1.0);
                }
                else {
                    fragColor = vec4(applyTimeStopMask(rgb, maskAlpha), 1.0);
                }
            }
        }
        else {
            fragColor = vec4(applyTimeStopMask(rgb, maskAlpha), 1.0);
        }
    }
    else {
        fragColor = vec4(applyTimeStopMask(rgb, maskAlpha), 1.0);
    }
}
