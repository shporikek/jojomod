package com.github.standobyte.jojoimpl.stands.theworld.timestop.client;

import java.lang.reflect.Method;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;

import com.github.standobyte.jojo.core.JojoMod;
import com.github.standobyte.jojoimpl.stands.theworld.timestop.TimeStopEffect;
import com.github.standobyte.jojoimpl.stands.theworld.timestop.level.TimeStopClientLevelTracker;

import net.minecraft.client.Minecraft;
import net.minecraft.client.particle.Particle;
import net.minecraft.client.particle.TerrainParticle;
import net.minecraft.resources.ResourceKey;
import net.minecraft.world.entity.Entity;
import net.minecraft.world.entity.LivingEntity;
import net.minecraft.world.level.Level;
import net.neoforged.api.distmarker.Dist;
import net.neoforged.bus.api.EventPriority;
import net.neoforged.bus.api.SubscribeEvent;
import net.neoforged.fml.common.EventBusSubscriber;
import net.neoforged.neoforge.client.event.ClientTickEvent;

@EventBusSubscriber(modid = JojoMod.MOD_ID, value = Dist.CLIENT)
public class TimeStopClientState {
	public static float partialTick = 1;
	public static boolean isTimeStopped;
	public static boolean isCameraEntityFrozen;
	public static boolean canSeeInStoppedTime;
	public static TimeStopClientLevelTracker levelTimeStops = new TimeStopClientLevelTracker();

	private static final Map<Class<?>, Method> GET_USER_METHOD_CACHE = new ConcurrentHashMap<>();

	public static boolean isEntityFrozen(Entity entity) {
		return TimeStopEffect.getIsFrozenInTime(entity);
	}

	public static boolean shouldRenderInColorMask(Entity entity) {
		if (entity == null || TimeStopEffect.getIsFrozenInTime(entity)) {
			return false;
		}

		// 1. Сущность сама способна видеть и действовать в таймстопе (владелец таймстопа или другой юзер с резистом)
		if (TimeStopEffect.getCanSeeInTimeStopVar(entity)) {
			return entity instanceof LivingEntity;
		}

		// 2. Сущность является стендом, принадлежащим незамороженному владельцу таймстопа
		Entity owner = getStandOwner(entity);
		if (owner != null && !TimeStopEffect.getIsFrozenInTime(owner) && TimeStopEffect.getCanSeeInTimeStopVar(owner)) {
			// Отсекаем снаряды, ножи и временные сущности эффектов удара — оставляем только сам стенд
			return entity instanceof LivingEntity;
		}

		return false;
	}

	private static Entity getStandOwner(Entity entity) {
		Class<?> entityClass = entity.getClass();
		Method cachedMethod = GET_USER_METHOD_CACHE.computeIfAbsent(entityClass, cls -> {
			Class<?> current = cls;
			while (current != null && current != Object.class) {
				try {
					Method m = current.getDeclaredMethod("getUser");
					m.setAccessible(true);
					return m;
				} catch (NoSuchMethodException ignored) {
				}
				current = current.getSuperclass();
			}
			return null;
		});

		if (cachedMethod != null) {
			try {
				Object result = cachedMethod.invoke(entity);
				if (result instanceof Entity user) {
					return user;
				}
			} catch (Exception ignored) {
			}
		}
		return null;
	}

	@SubscribeEvent(priority = EventPriority.HIGHEST)
	public static void tick(ClientTickEvent.Pre event) {
		Minecraft mc = Minecraft.getInstance();
		Entity entity = mc.cameraEntity;
		if (entity == null) entity = mc.player;
		isTimeStopped = entity != null && TimeStopEffect.getIsInsideTimeStop(entity);
		isCameraEntityFrozen = isTimeStopped && TimeStopEffect.getIsFrozenInTime(entity);
		canSeeInStoppedTime = isTimeStopped && TimeStopEffect.getCanSeeInTimeStopVar(entity);

		if (levelTimeStops.dimension != null) {
			ResourceKey<Level> curDimension = mc.level != null ? mc.level.dimension() : null;
			if (curDimension == null || curDimension != levelTimeStops.dimension) {
				levelTimeStops.clear();
			}
		}
	}

	public static boolean addParticleInStoppedTime(Particle particle) {
		Class<?> particleClass = particle.getClass();
		return particleClass == TerrainParticle.class;
	}

}
