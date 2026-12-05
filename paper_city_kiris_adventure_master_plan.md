# Master Plan — Paper City: Kiri's Adventure (Godot 4 Mobile · v1.1)

Tài liệu tổng hợp toàn bộ kế hoạch thiết kế, mỹ thuật 2D chibi cắt giấy trên không gian 2.5D, cơ chế di chuyển–chiến đấu, cốt truyện 50 màn chơi, cân bằng kinh tế nâng cấp, các tính năng mở rộng **v1.0 – v1.1** đã tích hợp vào mã nguồn Godot 4 và lộ trình **v1.2** cho nền tảng Mobile.

## 1. Thông tin dự án & Xuất bản Google Play

| Hạng mục | Cấu hình đã chốt |
| :--- | :--- |
| **Tên game (Google Play EN)** | `Paper City: Kiri's Adventure` (28/30 ký tự) |
| **Tên bản địa hóa (VN)** | `Kiri: Đi Cảnh Cắt Giấy 3D` (25/30 ký tự) |
| **Android Package Name** | `com.ngpdroid.papercityadventure` |
| **Engine & Renderer** | Godot 4.3+ · Renderer `Mobile` · Kiến trúc 2.5D (`CharacterBody3D` khóa trục `Z = 0`) |
| **Cấu hình màn hình Mobile** | `1280×720` (ngang), `Stretch Mode = canvas_items`, `Aspect = expand`, `Safe Area` qua `DisplayServer.get_display_safe_area()` |
| **Nén Texture & Xuất bản** | Bật `Import ETC2 ASTC`, xuất `.aab` hỗ trợ `arm64-v8a` & `armeabi-v7a`, bật `immersive_mode` |
| **Mô tả ngắn (EN · 77 ký tự)** | `Jump, fight bosses & collect 5 Jade Shards in a 3D paper-cut city platformer!` |
| **Mô tả ngắn (VI · 74 ký tự)** | `Nhảy kép, hạ Boss & tìm 5 Mảnh Ngọc trong game đi cảnh 3D cắt giấy 50 màn!` |

## 2. Định hướng Mỹ thuật 2D Chibi Cắt Giấy & 5 Lớp Chiều Sâu

Thế giới game được dựng như một **hộp sân khấu rối giấy thu nhỏ** đặt trong không gian 3D thực thụ (camera góc hẹp `FOV = 38°`), kết hợp một nguồn sáng chính [`DirectionalLight3D`](https://docs.godotengine.org/en/stable/classes/class_directionallight3d.html) chiếu xiên đổ bóng cứng từ lớp trước lên lớp sau và các đèn phụ `OmniLight3D` ấm tại cột đèn đường (tắt đổ bóng trên đèn phụ để giữ 60 FPS trên điện thoại). Toàn bộ nhân vật Kiri (Lv.1–Lv.5 cho cả 5 vũ khí), quái và 5 Boss Khủng dùng hoạt ảnh vẽ từng khung hình `AnimatedSprite3D` phong cách 2D chibi viền nâu đậm, chuẩn hóa đồng nhất chiều cao thân `172px` trên khung `384×256`.

| Lớp trục Z | Vị trí Z | Thành phần chính | Kỹ thuật Godot 4 |
| :--- | :--- | :--- | :--- |
| **Tiền cảnh (Foreground)** | `Z = +2.5 → +4.0` | Cỏ cắt tối màu, cột đèn đường lướt nhanh | `Sprite3D` (`alpha_cut = Discard`) |
| **Mặt phẳng chơi chính** | `Z = 0.0` | Kiri (`KiriSprite25D` + `AnimatedSprite3D`), Pet Hạc Giấy, Quái & Boss 2D chibi, Địa hình động, Xu, Hạc Giấy ẩn | `CharacterBody3D` + `AnimatedSprite3D` |
| **Trung cảnh gần** | `Z = -2.5 → -5.0` | Cây gấp giấy, cửa hàng phố cổ, mái ngói | `Sprite3D` (`shaded = true`) / `MultiMeshInstance3D` |
| **Trung cảnh xa** | `Z = -8.0 → -12.0` | Dãy nhà phố, cầu vượt cắt lớp | `Sprite3D` / `GridMap` |
| **Hậu cảnh (Skyline)** | `Z = -14.0 → -18.0` | Đường chân trời Full HD `1920×1080`, mặt đất `1920×540` đổi theo 5 Chương | `Sprite3D` + `ProceduralSkyMaterial` |

## 3. Cơ chế Di chuyển, Nhảy kép & Điều khiển Cảm ứng Mobile

Mục tiêu cốt lõi là tăng chiều sâu chiến đấu mà **tuyệt đối không thêm nút cảm ứng thừa trên màn hình ngang điện thoại**:

* **Di chuyển ngang & Địa hình:** Tốc độ chạy `7.8 m/s`, gia tốc tăng tốc/phanh gọn trên nền khô. Lội **vũng lầy** giảm 50% tốc độ chạy và 35% lực nhảy.
* **Nhảy biến thiên & Nhảy kép (Double Jump):** Nhấp nhẹ nhảy thấp; giữ nhảy cao; bấm lần 2 trên không kích hoạt **Double Jump** vượt tường cao. Trọng lực rơi `1.6x` (`44.8` vs `28.0`), kèm **Coyote Time (`0.12s`)** và **Jump Buffer (`0.12s`)**.
* **Bố cục 2 cụm chạm tối giản (giữ nguyên qua v1.1):**
  * **Góc dưới trái:** 2 nút `TouchScreenButton` Trái/Phải bật `passby_press = true`.
  * **Góc dưới phải:** 1 nút **Nhảy** cỡ lớn + 1 nút **Đánh** duy nhất + 2 ô chạm đổi nhanh tối đa 2 vũ khí mang theo (không có nút nhặt đồ trên màn hình).

## 4. Hệ thống Chiến đấu, 5 Vũ khí & Khiên Giáp (Lv.1 → Lv.5)

* **Vòng lặp vũ khí & kinh tế:** Kiri nhận miễn phí **Kiếm Giấy** ở Màn 1; 4 vũ khí còn lại mua mở khóa vĩnh viễn trong Shop bằng Xu; mang tối đa **2 vũ khí** vào màn, kích hoạt **1 vũ khí** tại một thời điểm; đạn vũ khí tầm xa tự động hồi theo thời gian và đầy lại đầu mỗi màn.

| Trang bị | Giá mở khóa | Tầm đánh & Sát thương (Lv.1 → Lv.5) | Hồi chiêu | Vai trò & Khắc chế |
| :--- | :--- | :--- | :--- | :--- |
| **Dậm đầu (Tay không)** | `0 Xu` | Cận chiến · `18 → 38 DMG` (+Ngọc & Phù Hiệu) | Vô hạn | Bật nảy trên đầu quái, xuyên khiên Lính Bìa Cứng. |
| **Kiếm Giấy** | `0 Xu` (Màn 1) | `1.5m` · `3 → 7 DMG` (scale chuẩn) | `0.24s` | Đánh cận chiến nhanh; Tụ lực phóng Sóng Gió Cắt Giấy 5.2m. |
| **Gậy Gỗ** | `300 Xu` | `2.6m` · `2 → 5 DMG` · Đẩy lùi `7.5 m/s` | `0.38s` | Tầm cận chiến dài, phá khiên Lính Bìa Cứng; Tụ lực xoay 360°. |
| **Phi Tiêu** | `500 Xu` | `8.5m` · `1.5 → 4 DMG` | `0.18s` | Tỉa nhanh quái bay, đánh dấu cộng hưởng **+35% DMG** cận chiến; Tụ lực bắn quạt 3 chiếc. |
| **Cung Tên** | `850 Xu` | `14.0m` · `3 → 8 DMG` | `0.48s` | Bắn tầm xa diệt Ong Giấy & Pháo Hoa Giấy; Tụ lực bắn tên xuyên hàng. |
| **Bom Giấy** | `1.200 Xu` | `6.5m` parabol · `AoE 2.4m` · `6 → 15 DMG` | `0.75s` | Phá khiên, dọn Slime tách đôi, phá **Tường Bìa Nứt**; Tụ lực nổ bán kính `3.6m`. |
| **Khiên Giấy (Giáp)** | Nâng cấp Shop | `1 → 5 lớp giáp` · HP `100 → 200` | Tự hồi ở Lv.5 | Nâng cấp ngoại hình trang phục & khiên Kiri qua 5 cấp tiến hóa. |

## 5. Mở rộng Lối chơi v1.0 – v1.1 (Đã tích hợp vào Mã nguồn Godot 4)

Tham chiếu thiết kế từ 4 tựa game đi cảnh 2D chuẩn mực: [Shovel Knight: Shovel of Hope](https://www.yachtclubgames.com/games/shovel-knight-shovel-of-hope/) (vũ khí đa năng bật nảy pogo & phòng bí mật), [Rayman Legends](https://www.ubisoft.com/en-us/game/rayman/legends) (nhịp màn rượt đuổi & sưu tầm giải cứu ẩn), [Hollow Knight](https://www.hollowknight.com/) (tùy biến lối chơi thụ động bằng phù hiệu) và [Dead Cells](https://dead-cells.com/) (cộng hưởng 2 vũ khí, lướt né i-frame & quái có khắc chế rõ rệt).

### 5.1. Bốn lớp kỹ năng ngữ cảnh (0 nút cảm ứng thêm)
1. **Đòn Bổ Bật Nảy — Air Pogo Strike (`player_3d.gd`):** Nhấn Đánh khi đang ở trên không với Kiếm hoặc Gậy để bổ xuống dưới; trúng đầu quái sẽ gây sát thương, bật Kiri nảy lên cao (`86%` lực nhảy) và hồi lại lượt Nhảy Kép.
2. **Tụ Lực Vũ Khí — Weapon Charge Attack (`player_3d.gd` + `projectile_3d.gd`):** Giữ nút Đánh `≥ 0.60s` rồi thả để tung đòn nâng cao riêng cho cả 5 vũ khí (Sóng Gió Kiếm, Gậy Xoay 360°, Quạt 3 Phi Tiêu, Tên Xuyên Hàng, Bom Cầu Lửa `AoE 3.6m`), đồng thời phá được Tường Bìa Nứt.
3. **Lướt Gấp Giấy — Paper Fold Dash (`player_3d.gd`):** Nhấn đúp nhanh nút Trái hoặc Phải trong `0.26s` để lướt ngang tốc độ `18 m/s` trong `0.18s`, kèm `0.18s` i-frame xuyên đạn Boss/Pháo Hoa Giấy (hồi chiêu `1.4s`).
4. **Cộng Hưởng 2 Vũ Khí (`game_manager.gd` + `projectile_3d.gd`):** Quái trúng Phi Tiêu bị đánh dấu `2.5s`; đòn Kiếm hoặc Gậy kế tiếp gây **+35% sát thương**.

### 5.2. Hệ thống 6 Phù Hiệu Giấy (Origami Charms · 2 ô thụ động)
Mua và gắn tối đa **2 Phù Hiệu** trong Shop (Main Menu & sau mỗi màn) mà không chiếm diện tích HUD:
* **Bước Chân Gió (`400 Xu`):** +12% tốc độ chạy.
* **Bật Nảy Dẻo (`500 Xu`):** +20% lực bật nảy Pogo & sát thương dậm đầu.
* **Hút Xu Nhẹ (`600 Xu`):** Hút Xu tự động bán kính `3.6m` ngay từ Chương 1.
* **Khiên Cứng (`700 Xu`):** Giảm 25% thời gian hồi giáp Khiên.
* **Mắt Diều Hâu (`900 Xu`):** +15% sát thương cho Phi Tiêu, Cung Tên và Bom Giấy.
* **Hồi Sinh Giấy (`1.500 Xu`):** Tự cứu Kiri 1 lần/màn khi HP về 0 (hồi 65% HP, không mất Tim).

### 5.3. Thú Cưng Đồng Hành: Chim Hạc Giấy (`pet_origami_crane.gd`)
* Mở khóa miễn phí từ Màn 11 (hoặc mua nâng cấp `Lv.1 → Lv.3` tại Shop).
* Bay theo vai Kiri, tự động mở rộng tầm hút Xu, phát sáng cảnh báo khi đi ngang **Tường Bìa Nứt bí mật**, và từ `Lv.2+` tự động mổ hỗ trợ quái trong tầm `5.8m`.

### 5.4. Hệ sinh thái Quái vật Khắc chế & Địa hình Động (`scripts/enemies/`, `scripts/world/`)
* **Lính Khiên Bìa Cứng (`enemy_shield_bearer.gd`):** Chặn đòn Kiếm & Phi Tiêu đánh trực diện; bị phá khiên bởi Gậy Gỗ, Bom Giấy, đòn Tụ lực hoặc đánh Pogo từ trên cao.
* **Ong Giấy Bay (`enemy_paper_wasp.gd`):** Bay hình sin tầm cao và lao chéo xuống; tối ưu tỉa bằng Cung Tên và Phi Tiêu.
* **Slime Giấy Mủn (`enemy_paper_slime.gd`):** Khi chết tách thành 2 Slime con nhảy tỏa hai bên; tối ưu dọn bằng Bom Giấy hoặc Gậy xoay 360°.
* **Pháo Hoa Giấy Tầm Xa (`enemy_turret_sniper.gd`):** Hiện cảnh báo `0.7s` rồi bắn đạn thẳng tốc độ cao; khắc chế bằng Lướt Gấp Giấy hoặc Cung Tên.
* **Địa hình động (`dynamic_platform.gd`):** **Mái Hiên Lò Xo** (bật cao `19.5 m/s`), **Cầu Giấy Mủn** (rung `0.8s` rồi sập & tự hồi sau `3.2s`), **Quạt Gió Đẩy Lên** (nâng Kiri lơ lửng qua khe gai) và **Tường Bìa Nứt (`cracked_wall.gd`)** thưởng `+35 Xu` & mở đường lấy Hạc Giấy ẩn.
* **Màn Rượt Đuổi Giữa Chương (Màn 5, 15, 25, 35, 45):** Kích hoạt **Sóng Giấy Cuốn** đuổi phía sau kết hợp chuỗi Mái Hiên Lò Xo và hàng Xu dài tạo nhịp chạy liên tục.

### 5.5. Vật phẩm Tạm Thời, 3 Hạc Giấy Ẩn & Đấu Trường 5 Boss (Boss Rush)
* **3 Vật phẩm tạm thời tự kích hoạt khi chạm (`temp_powerup.gd`):** **Máy Bay Giấy** (12s, giữ Nhảy để lướt chậm), **Nam Châm Vàng** (15s, hút Xu bán kính `12m`), **Bong Bóng Bìa** (chặn 100% sát thương 1 đòn & đẩy lùi quái xung quanh).
* **3 Hạc Giấy ẩn mỗi màn (`origami_crane_collectible.gd`):** Tổng cộng `150 Hạc Giấy` xuyên suốt 50 màn (`+25 Xu`/con, hiển thị sao `★` trên từng ô màn ở Menu Chính).
* **Đấu Trường 5 Boss — Boss Rush (`game_manager.gd` + `level_controller.gd` + `main_menu.gd`):** Mở khóa sau Màn 50 (hoặc khi đủ 5 Mảnh Ngọc); đấu liên tiếp 5 Boss Khủng (hồi 50% HP + 1 Giáp sau mỗi Boss), thưởng `500 Xu` và lưu kỷ lục thời gian hoàn thành.

## 6. Cốt truyện & Cấu trúc 50 Màn Chơi (5 Chương × 10 Màn)

| Chương & Màn | Quận & Bầu trời | Màn Rượt Đuổi | Boss Khủng (Mốc 10) | Mảnh Ngọc Bội & Buff vĩnh viễn |
| :--- | :--- | :--- | :--- | :--- |
| **Ch.1 · Màn 1–10** | Công viên Ngoại ô (Bình minh) | Màn 5 | **Màn 10:** Cá Sấu Thiết Giáp Khổng Lồ | **Ngọc Gốc Rễ:** +10% tốc độ chạy & giảm lún vũng lầy |
| **Ch.2 · Màn 11–20** | Phố cổ Bìa cứng (Hoàng hôn) | Màn 15 | **Màn 20:** Nhện Chúa Dệt Bìa | **Ngọc Dây Nối:** Hút xu tự động trong phạm vi gần |
| **Ch.3 · Màn 21–30** | Cống ngầm & Đầm lầy | Màn 25 | **Màn 30:** Quái Vật Bùn Giấy | **Ngọc Nền Móng:** Giảm 25% thời gian hồi giáp Khiên |
| **Ch.4 · Màn 31–40** | Cầu vượt Đêm Neon | Màn 35 | **Màn 40:** Robot Carton Khổng Lồ | **Ngọc Nhịp Cầu:** Double Jump cao thêm +12% |
| **Ch.5 · Màn 41–50** | Tháp Trung tâm (Bão chớp) | Màn 45 | **Màn 50:** Kiến Trúc Sư Gấp Giấy | **Ngọc Ánh Sáng:** Ghép đủ Ngọc Bội Hoàn Chỉnh |

## 7. Lộ trình triển khai tiếp theo (v1.2 & Xuất bản)

1. **Nhân vật mở khóa #2 — Mina (Cô Bé Kéo Vàng) [v1.2]:** Mở khóa sau Màn 50 hoặc 3 Mảnh Ngọc; chạy nhanh hơn 15%, nhảy cao hơn 10%, dùng cặp Kéo Thủ Công chém đôi liên hoàn tầm ngắn, đổi lại ít hơn 1 Tim tối đa.
2. **Chế độ Tháp Giấy Vô Tận & Nhiệm vụ Ông Cụ Vá Sách [v1.2]:** Ghép ngẫu nhiên các đoạn địa hình tăng dần độ khó để cày Xu nâng cấp full Lv.5, kèm nhiệm vụ thử thách chương (qua màn không mất máu, sưu tầm Hạc Giấy).
3. **Nâng cấp Sprite 2D Chibi riêng cho 4 quái mới & Pet Hạc Giấy:** Thay thế phần khối 3D cắt giấy tạm thời trên 4 quái v1.1 (Lính Khiên, Ong Giấy, Slime, Pháo Giấy) và Pet Hạc Giấy bằng bộ `AnimatedSprite3D` 2D chibi đồng bộ.
4. **Âm thanh giấy & Xuất bản Google Play:** Bổ sung SFX chất liệu giấy (sột soạt, xé giấy, bật lò xo, tiếng xu), nhạc nền 5 Chương, tắt 2 cờ `DEBUG_UNLOCK_ALL_*` trong `game_manager.gd`, ký số keystore và xuất `.aab`.

## 8. Tài liệu tham khảo chính thức

1. [CharacterBody3D — Godot Engine Documentation](https://docs.godotengine.org/en/stable/classes/class_characterbody3d.html)
2. [Sprite3D](https://docs.godotengine.org/en/stable/classes/class_sprite3d.html) & [AnimatedSprite3D — Godot Engine Documentation](https://docs.godotengine.org/en/stable/classes/class_animatedsprite3d.html)
3. [DirectionalLight3D](https://docs.godotengine.org/en/stable/classes/class_directionallight3d.html) & [3D lights and shadows — Godot Engine Documentation](https://docs.godotengine.org/en/stable/tutorials/3d/lights_and_shadows.html)
4. [ResourceLoader](https://docs.godotengine.org/en/stable/classes/class_resourceloader.html) & [Change scenes manually — Godot Engine Documentation](https://docs.godotengine.org/en/stable/tutorials/scripting/change_scenes_manually.html)
5. [Metadata & Store Listing Guidelines — Google Play Console Help](https://support.google.com/googleplay/android-developer/answer/9898842?hl=en)
6. [Yacht Club Games — Shovel Knight: Shovel of Hope](https://www.yachtclubgames.com/games/shovel-knight-shovel-of-hope/)
7. [Ubisoft — Rayman Legends](https://www.ubisoft.com/en-us/game/rayman/legends)
8. [Team Cherry — Hollow Knight](https://www.hollowknight.com/)
9. [Motion Twin — Dead Cells](https://dead-cells.com/)
