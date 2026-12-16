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
    float maskWeight = smoothstep(0.88, 0.98, maskAlpha);
    return mix(desaturate(rgb), rgb, maskWeight);
}

// Спектральный радужный градиент для кромки волны как в аниме
vec3 spectralGradient(float t) {
    return 0.5 + 0.5 * cos(6.28318 * (t + vec3(0.0, 0.33, 0.67)));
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
            bool isExpanding = false;
            bool isCollapsing = false;

            if (TSEffectTiming < 0.18) {
                float p = TSEffectTiming / 0.18;
                // Плавное ускорение волны при раскрытии
                effectRadiusWorld = maxRadius * (1.0 - pow(1.0 - p, 2.2));
                isExpanding = true;
            }
            else if (TSEffectTiming < 0.90) {
                effectRadiusWorld = maxRadius;
            }
            else {
                float p = (1.0 - TSEffectTiming) / 0.10;
                // Резкое схлопывание сферы в точку
                effectRadiusWorld = maxRadius * pow(p, 1.8);
                isCollapsing = true;
            }

            float distFromCenter = distance(texCoordCorr, centerCoord);

            // Короткая вспышка в момент пика раскрытия и перед схлопыванием
            float peakFlash = exp(-pow((TSEffectTiming - 0.18) * 35.0, 2.0)) * 0.35;
            float collapseFlash = exp(-pow((TSEffectTiming - 0.90) * 40.0, 2.0)) * 0.30;
            float totalFlash = peakFlash + collapseFlash;

            if (distFromCenter < effectRadiusWorld) {
                float edgeRatio = distFromCenter / max(effectRadiusWorld, 0.0001);

                // Тряска камеры сильнее при раскрытии и затухает к концу
                float shakeEnv = isExpanding ? 1.35 : (isCollapsing ? 1.15 : (1.0 - TSEffectTiming * 0.75));
                float shakeStrength = 0.011 * shakeEnv;
                vec2 shakeOffset = vec2(
                    sin(TSTicks * 3.1) * cos(TSTicks * 1.5),
                    cos(TSTicks * 3.7) * sin(TSTicks * 1.9)
                ) * shakeStrength;

                // Несколько ударных колец внутри сферы (эффект пространственной линзы)
                float distortionAmount = 0.48;
                float primaryWave = sin(distFromCenter * 46.0 - TSTicks * 1.8) * 0.024 * (1.0 - edgeRatio);
                float secondaryRipple = sin(distFromCenter * 95.0 - TSTicks * 3.2) * 0.010 * smoothstep(0.3, 0.95, edgeRatio);
                float edgePinch = smoothstep(0.85, 1.0, edgeRatio) * 0.12; // сильное преломление у самой границы
                float f = 1.0 - distortionAmount * edgeRatio + primaryWave + secondaryRipple - edgePinch;

                vec2 baseCoord = CenterScreenCoord + (texCoordCorr - centerCoord) * f / sizeCorr + shakeOffset;

                // Усиленная хроматическая аберрация у краёв сферы
                vec2 dirFromCenter = normalize(texCoord - CenterScreenCoord + vec2(0.0001));
                float chromaShift = (0.005 + pow(edgeRatio, 2.0) * 0.018);

                float r = texture(DiffuseSampler, clamp(baseCoord + dirFromCenter * chromaShift, 0.001, 0.999)).r;
                float g = texture(DiffuseSampler, clamp(baseCoord, 0.001, 0.999)).g;
                float b = texture(DiffuseSampler, clamp(baseCoord - dirFromCenter * chromaShift, 0.001, 0.999)).b;
                vec3 rgbNew = vec3(r, g, b);

                // Инверсия с лёгким контрастом как в аниме
                vec3 invertedColor = 1.0 - rgbNew;
                invertedColor = mix(invertedColor, invertedColor * invertedColor * 1.15, 0.25);

                // Спектральная радужная кромка по краю сферы + яркий неоновый ободок
                float rimMask = smoothstep(0.82, 0.995, edgeRatio);
                float innerRing = smoothstep(0.65, 0.72, edgeRatio) * (1.0 - smoothstep(0.72, 0.78, edgeRatio));
                vec3 rainbowRim = spectralGradient(edgeRatio * 2.5 - TSTicks * 0.06);
                vec3 electricBlue = vec3(0.40, 0.82, 1.0);

                invertedColor = mix(invertedColor, mix(electricBlue, rainbowRim, 0.65), rimMask * 0.55);
                invertedColor += rainbowRim * innerRing * 0.18;
                invertedColor += vec3(0.85, 0.93, 1.0) * totalFlash;

                fragColor = vec4(invertedColor, 1.0);
            }
            else {
                // Внешняя ударная волна прямо перед фронтом сферы (преломление воздуха до того, как сфера накроет пиксель)
                float outerDist = distFromCenter - effectRadiusWorld;
                float shockBand = exp(-pow(outerDist * 45.0, 2.0)) * (isExpanding || isCollapsing ? 1.0 : 0.0);

                vec3 baseOut = (TSEffectTiming < 0.18) ? rgb : applyTimeStopMask(rgb, maskAlpha);

                if (shockBand > 0.01) {
                    vec2 dirFromCenter = normalize(texCoord - CenterScreenCoord + vec2(0.0001));
                    vec2 warpedCoord = clamp(texCoord - dirFromCenter * shockBand * 0.018, 0.001, 0.999);
                    vec3 warpedRgb = texture(DiffuseSampler, warpedCoord).rgb;
                    if (TSEffectTiming >= 0.18) {
                        warpedRgb = applyTimeStopMask(warpedRgb, maskAlpha);
                    }
                    vec3 rimTint = spectralGradient(outerDist * 15.0 - TSTicks * 0.08);
                    baseOut = mix(warpedRgb, warpedRgb + rimTint * 0.35, shockBand);
                }

                baseOut += vec3(0.85, 0.93, 1.0) * totalFlash;
                fragColor = vec4(baseOut, 1.0);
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
