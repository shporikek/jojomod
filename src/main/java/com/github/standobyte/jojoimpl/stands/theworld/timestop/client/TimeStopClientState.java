	public static boolean shouldRenderInColorMask(Entity entity) {
		if (entity == null || TimeStopEffect.getIsFrozenInTime(entity)) {
			return false;
		}
		
		// Проверяем, является ли сама сущность тем, кто может двигаться/видеть в таймстопе
		if (TimeStopEffect.getCanSeeInTimeStopVar(entity)) {
			return true;
		}

		// Если это стенд (или сущность с владельцем getUser()), проверяем его владельца
		Entity user = getStandOwner(entity);
		if (user != null && !TimeStopEffect.getIsFrozenInTime(user) && TimeStopEffect.getCanSeeInTimeStopVar(user)) {
			// Отсекаем снаряды/ножи/эффекты ударов — пускаем только сам стенд (LivingEntity)
			return entity instanceof net.minecraft.world.entity.LivingEntity;
		}

		return false;
	}

	private static Entity getStandOwner(Entity entity) {
		Class<?> cls = entity.getClass();
		while (cls != null && cls != Object.class) {
			try {
				java.lang.reflect.Method m = cls.getDeclaredMethod("getUser");
				m.setAccessible(true);
				Object result = m.invoke(entity);
				if (result instanceof Entity user) {
					return user;
				}
			} catch (Exception ignored) {
			}
			cls = cls.getSuperclass();
		}
		return null;
	}

