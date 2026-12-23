/// How a sticker's scene moves. One scene class per family.
enum RecapMotionFamily { rise, rush, clash, comeback, pileUp, gather }

/// All sticker designs, declared in priority order (PRD section 4). The order
/// also breaks ties between stickers that share a PRD number.
enum RecapStickerType {
  stateKing('state_king', 1, RecapMotionFamily.rise),
  stateQueen('state_queen', 1, RecapMotionFamily.rise),
  skyHigh('sky_high', 2, RecapMotionFamily.rise),
  hotStreak('hot_streak', 2, RecapMotionFamily.rush),
  medalMagnet('medal_magnet', 2, RecapMotionFamily.clash),
  walkingGreenFlag('walking_green_flag', 2, RecapMotionFamily.gather),
  toughToBeat('tough_to_beat', 3, RecapMotionFamily.clash),
  bandagedFlame('bandaged_flame', 4, RecapMotionFamily.comeback),
  swissArmyKnife('swiss_army_knife', 5, RecapMotionFamily.pileUp),
  boomerang('boomerang', 6, RecapMotionFamily.comeback),
  lightningLegs('lightning_legs', 7, RecapMotionFamily.rush),
  hatchingStar('hatching_star', 8, RecapMotionFamily.gather),
  slowAndSteady('slow_and_steady', 9, RecapMotionFamily.pileUp),
  medalJar('medal_jar', 10, RecapMotionFamily.pileUp),
  sunriseMug('sunrise_mug', 11, RecapMotionFamily.pileUp),
  fullHouse('full_house', 12, RecapMotionFamily.pileUp),
  tortyOClock('torty_o_clock', 13, RecapMotionFamily.pileUp),
  neverWalksAlone('never_walks_alone', 14, RecapMotionFamily.gather),
  sneakerLadder('sneaker_ladder', 15, RecapMotionFamily.rise),
  peasInAPod('peas_in_a_pod', 16, RecapMotionFamily.gather),
  highFive('high_five', 17, RecapMotionFamily.gather),
  shiftingGears('shifting_gears', 18, RecapMotionFamily.rush),
  greenFootprint('green_footprint', 19, RecapMotionFamily.gather);

  const RecapStickerType(this.apiId, this.priority, this.family);

  final String apiId;
  final int priority;
  final RecapMotionFamily family;

  static RecapStickerType? fromApiId(Object? id) {
    for (final type in values) {
      if (type.apiId == id) return type;
    }
    return null;
  }
}
