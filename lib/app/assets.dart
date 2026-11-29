/// Satu tempat untuk semua path aset, supaya mengganti gambar tidak menyentuh kode layar.
enum Expr { idle, thinking, happy, encourage, surprised }

class Assets {
  static const logo = 'assets/images/logo.png';
  static const star = 'assets/images/rewards/reward_star.png';
  static const medal = 'assets/images/rewards/reward_medal.png';
  static const trophy = 'assets/images/rewards/reward_trophy.png';
  static const crown = 'assets/images/rewards/reward_crown.png';
  static const chest = 'assets/images/rewards/reward_chest.png';
  static const gift = 'assets/images/rewards/reward_gift.png';

  static String region(String file) => 'assets/images/regions/$file';
  static String sticker(String file) => 'assets/images/stickers/$file';

  static String object(String name) {
    const decor = {'flower', 'tree', 'mushroom', 'bush', 'rock', 'log', 'sign'};
    return decor.contains(name) ? 'assets/images/decor/env_$name.png' : 'assets/images/objects/obj_$name.png';
  }

  static String face(String avatar) =>
      avatar == 'girl' ? 'assets/images/expressions/girl_happy.png' : 'assets/images/expressions/boy_happy.png';

  /// Ekspresi per keadaan game (lihat README paket aset).
  static String expression(String avatar, Expr e) {
    final girl = avatar == 'girl';
    final name = switch (e) {
      Expr.idle => girl ? 'girl_idle' : 'boy_happy',
      Expr.thinking => girl ? 'girl_idle' : 'boy_surprised',
      Expr.happy => girl ? 'girl_celebrate' : 'boy_celebrate',
      Expr.encourage => girl ? 'girl_encourage' : 'boy_encourage',
      Expr.surprised => girl ? 'girl_surprised' : 'boy_surprised',
    };
    return 'assets/images/expressions/$name.png';
  }

  static String poseMain(String avatar) =>
      avatar == 'girl' ? 'assets/images/poses/girl_pose_wave.png' : 'assets/images/poses/boy_pose_cheer.png';
  static String poseCelebrate(String avatar) =>
      avatar == 'girl' ? 'assets/images/poses/girl_pose_star.png' : 'assets/images/poses/boy_pose_jump.png';
  static String poseRun(String avatar) =>
      avatar == 'girl' ? 'assets/images/poses/girl_pose_jump.png' : 'assets/images/poses/boy_pose_run.png';
}
