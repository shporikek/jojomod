	@Inject(method = "renderEntity", at = @At("TAIL"))
	private void captureUnfrozenEntityMask(Entity entity, double camX, double camY, double camZ,
			float partialTick, PoseStack poseStack, MultiBufferSource bufferSource, CallbackInfo ci) {
		if (jojo$renderingMask || !TimeStopClientState.isTimeStopped) return;
		if (!TimeStopClientState.shouldRenderInColorMask(entity)) return;

		jojo$renderingMask = true;
		try {
			Minecraft mc = Minecraft.getInstance();
			RenderTarget mainTarget = mc.getMainRenderTarget();
			RenderTarget maskTarget = TimeStopShader.getOrCreateMaskTarget();

			maskTarget.copyDepthFrom(mainTarget);
			maskTarget.bindWrite(false);

			double x = Mth.lerp(partialTick, entity.xOld, entity.getX()) - camX;
			double y = Mth.lerp(partialTick, entity.yOld, entity.getY()) - camY;
			double z = Mth.lerp(partialTick, entity.zOld, entity.getZ()) - camZ;
			float yaw = Mth.lerp(partialTick, entity.yRotO, entity.getYRot());

			int light = entityRenderDispatcher.getPackedLightCoords(entity, partialTick);
			entityRenderDispatcher.render(entity, x, y, z, yaw, partialTick, poseStack, jojo$maskBufferSource, light);
			jojo$maskBufferSource.endBatch();

			TimeStopShader.markMaskDirty();
			mainTarget.bindWrite(false);
		} finally {
			jojo$renderingMask = false;
		}
	}

