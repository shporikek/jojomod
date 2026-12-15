package com.github.standobyte.jojoimpl.stands;

import static com.github.standobyte.jojo.init.power.ModStands.SWITCH_SPECIAL;
import static com.github.standobyte.jojo.init.power.ModStands.USE_SPECIAL;

import org.jetbrains.annotations.ApiStatus;

import com.github.standobyte.jojo.init.power.ModStandAbilities;
import com.github.standobyte.jojo.powersystem.MovesetBuilder;
import com.github.standobyte.jojo.powersystem.ability.controls.InputKey;
import com.github.standobyte.jojo.powersystem.ability.controls.InputKey.Modifier;
import com.github.standobyte.jojo.powersystem.ability.controls.InputMethod;
import com.github.standobyte.jojo.powersystem.standpower.StandStats;
import com.github.standobyte.jojo.powersystem.standpower.StandUnlockableSkill;
import com.github.standobyte.jojo.powersystem.entityaction.ActionPhase;
import com.github.standobyte.jojo.powersystem.standpower.entity.EntityStandType;

import net.minecraft.resources.ResourceLocation;

public class StandInitTheWorld {

    @ApiStatus.Internal
    public static EntityStandType create(ResourceLocation id) {
        return new EntityStandType(
                // The World's original stats are intentionally preserved.
                new StandStats.Builder()
                .power(19)
                .speed(18.5)
                .range(5, 10)
                .durability(20)
                .precision(12)
                .build(),

                new MovesetBuilder()

                .addHumanoidStandStuff()

                // Shared Star Platinum combat moveset. Star Finger and Inhale
                // are deliberately excluded; The World's time-stop remains intact.
                .addAbility("punch", ModStandAbilities.PUNCH)
                .addAbility("punch2", ModStandAbilities.PUNCH)
                .addAbility("punch3", ModStandAbilities.PUNCH)
                .addAbility("punch4", ModStandAbilities.PUNCH, punch -> {
                    punch.setDefaultPhaseLength(ActionPhase.WINDUP, 5);
                })
                .addAbility("barrage", ModStandAbilities.BARRAGE)
                .addAbility("heavy_punch", ModStandAbilities.HEAVY_PUNCH)
                .addAbility("finisher_uppercut", ModStandAbilities.HEAVY_UPPERCUT, punch -> {
                    punch.initIsFinisher();
                })
                .addAbility("heavy_charged", ModStandAbilities.HEAVY_CHARGED)
                .addAbility("grab", ModStandAbilities.GRAB)
                .addAbility("grab_throw", ModStandAbilities.GRAB_THROW)
                .addAbility("grab_punch", ModStandAbilities.PUNCH, punch -> {
                    punch.initIsGrabVariation();
                })
                .addAbility("grab_barrage", ModStandAbilities.BARRAGE, punch -> {
                    punch.initIsGrabVariation();
                })
                .addAbility("grab_heavy_punch", ModStandAbilities.HEAVY_PUNCH, punch -> {
                    punch.initIsGrabVariation();
                })
                .addAbility("grab_uppercut", ModStandAbilities.HEAVY_UPPERCUT, punch -> {
                    punch.initIsGrabVariation();
                    punch.initIsFinisher("grab_heavy_punch");
                })
                .addAbility("guard", ModStandAbilities.GUARD)
                .addAbility("block_toss", ModStandAbilities.BLOCK_TOSS)
                .addAbility("bearing_shot", ModStandAbilities.BEARING_SHOT)

                .addAbility("time_stop", ModStandAbilities.TIME_STOP)
                .addAbility("time_resume", ModStandAbilities.TIME_RESUME)

                .makeControlScheme("hotbar")
                    .bind("punch", InputMethod.CLICK, InputKey.LMB)
                    .bind("barrage", InputMethod.HOLD, InputKey.LMB)
                    .bind("heavy_punch", InputMethod.CLICK, InputKey.RMB)
                    .bind("heavy_charged", InputMethod.HOLD, InputKey.RMB)
                    .bind("guard", InputMethod.CLICK, InputKey.MMB)
                    .bind("grab", InputMethod.CLICK, InputKey.RMB.withModifier(Modifier.CONTROL))
                    .bind("grab_throw", InputMethod.HOLD, InputKey.RMB)
                    .bind("block_toss", InputMethod.HOLD, InputKey.LMB)
                    .bind("bearing_shot", InputMethod.HOLD, InputKey.RMB)
                    .makeHotbar(0, USE_SPECIAL, SWITCH_SPECIAL)
                    .addToHotbar("time_stop", 0, InputMethod.HOLD)
                    .addHotbarSlotVariation("time_resume", "time_stop", Modifier.CONTROL, InputMethod.CLICK)
                .finalizeControlScheme()

                .addSkill(StandUnlockableSkill.startingAbility("punch"))
                .addSkill(StandUnlockableSkill.startingAbility("barrage"))
                .addSkill(StandUnlockableSkill.startingAbility("heavy_punch"))
                .addSkill(StandUnlockableSkill.startingAbility("finisher_uppercut").setIncomplete())
                .addSkill(StandUnlockableSkill.startingAbility("heavy_charged"))
                .addSkill(StandUnlockableSkill.startingAbility("grab"))
                .addSkill(StandUnlockableSkill.startingAbility("block_toss").setIncomplete())
                .addSkill(StandUnlockableSkill.unlockableAbility("grab_throw", 100).setIncomplete())
                .addSkill(StandUnlockableSkill.unlockableAbility("grab_terrain", 150)
                        .setNotYetImplemented().withAbility("terrain_throw"))
                .addSkill(StandUnlockableSkill.startingAbility("guard").setIncomplete())
                .addManualControlSkill()
                .addSkill(new StandUnlockableSkill("item_use").setIsStartingSkill().setIncomplete())
                .addSkill(StandUnlockableSkill.unlockableAbility("leap", 250).setNotYetImplemented())
                .addSkill(StandUnlockableSkill.startingAbility("ledge_grab").setNotYetImplemented())
                .addSkill(StandUnlockableSkill.unlockableAbility("ground_slam", 200).setNotYetImplemented())
                .addSkill(StandUnlockableSkill.unlockableAbility("uppercut_ground_throw", 200)
                        .setNotYetImplemented().prerequisiteSkill("ground_slam"))
                .addSkill(StandUnlockableSkill.startingAbility("enhanced_eyesight").setNotYetImplemented())
                // Keep The World's existing time-stop unlock cost and behavior.
                .addSkill(StandUnlockableSkill.unlockableAbility("time_stop", 500)
                        .setIncomplete().withAbility("time_resume"))

                , id)
            .discTooltipExperimental()
            .init(stand -> stand.discStoryPartPriority = 10);
    }
}
