# Master Plan — Paper City: Kiri's Adventure (Godot 4 Mobile)

Tài liệu tổng hợp toàn bộ kế hoạch thiết kế, mỹ thuật 3D cắt giấy, cơ chế di chuyển–chiến đấu, cốt truyện 50 màn chơi, cân bằng kinh tế nâng cấp và kiến trúc kỹ thuật trong Godot 4 cho nền tảng Mobile.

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

## 2. Định hướng Mỹ thuật 3D Cắt Giấy & 5 Lớp Chiều Sâu

Thế giới game được dựng như một **hộp sân khấu rối giấy thu nhỏ** đặt trong không gian 3D thực thụ (camera góc hẹp `FOV = 38°`), kết hợp một nguồn sáng chính [`DirectionalLight3D`](https://docs.godotengine.org/en/stable/classes/class_directionallight3d.html) chiếu xiên đổ bóng cứng từ lớp trước lên lớp sau và các đèn phụ `OmniLight3D` ấm tại cột đèn đường (tắt đổ bóng trên đèn phụ để giữ 60 FPS trên điện thoại).

| Lớp trục Z | Vị trí Z | Thành phần chính | Kỹ thuật Godot 4 |
| :--- | :--- | :--- | :--- |
| **Tiền cảnh (Foreground)** | `Z = +2.5 → +4.0` | Cỏ cắt tối màu, cột đèn đường lướt nhanh | `Sprite3D` (`alpha_cut = Discard`) |
| **Mặt phẳng chơi chính** | `Z = 0.0` | Kiri (model 3D cắt giấy có khớp thật), Cá sấu, Nhện, Boss, Xu, Chông, Vũng lầy, Tường thấp/cao | `CharacterBody3D` + `KiriRig3D` (3D Papercraft Articulated Rig) + hộp bìa carton |
| **Trung cảnh gần** | `Z = -2.5 → -5.0` | Cây gấp giấy, cửa hàng phố cổ, mái ngói | `Sprite3D` (`shaded = true`) / `MultiMeshInstance3D` |
| **Trung cảnh xa** | `Z = -8.0 → -12.0` | Dãy nhà phố, cầu vượt cắt lớp | `Sprite3D` / `GridMap` |
| **Hậu cảnh (Skyline)** | `Z = -14.0 → -18.0` | Đường chân trời cao ốc, bầu trời đổi theo thời gian trong ngày | `Sprite3D` + `ProceduralSkyMaterial` |

## 3. Cơ chế Di chuyển, Nhảy kép & Điều khiển Cảm ứng Mobile

Mục tiêu là giữ trải nghiệm mượt tay như Mario cổ điển nhưng **hạn chế tối đa số phím bấm trên màn hình ngang điện thoại**:

* **Di chuyển ngang & Địa hình:** Tốc độ chạy `7.8 m/s`, gia tốc tăng tốc/phanh gọn trên nền khô để căn mép chông chính xác. Khi lội **vũng lầy**, giảm 50% tốc độ chạy và giảm 35% lực nhảy.
* **Nhảy biến thiên & Nhảy kép (Double Jump):** Nhấp nhẹ nhảy thấp qua tường thấp hoặc dậm quái; giữ phím nhảy để nhảy cao qua hố chông; bấm lần 2 giữa không trung kích hoạt **Double Jump** vượt **tường cao** (không dùng bám tường phức tạp). Trọng lực lúc rơi nặng hơn `1.6x` lúc bay lên (`44.8` vs `28.0`), kèm **Coyote Time (`0.12s`)** và **Jump Buffer (`0.12s`)**.
* **Bố cục 2 cụm chạm tối giản:**
  * **Góc dưới trái:** 2 nút `TouchScreenButton` Trái/Phải bật `passby_press = true` để lướt ngón cái đổi hướng không cần nhấc tay.
  * **Góc dưới phải:** 1 nút **Nhảy** cỡ lớn + 1 nút **Đánh** duy nhất (làm mờ khi tay không); 2 ô icon nhỏ cạnh nút Đánh để chạm đổi nhanh giữa tối đa 2 vũ khí; nút **Nhặt/Đổi** chỉ hiện nổi tạm thời khi đứng sát vật phẩm dưới sàn.

## 4. Hệ thống Chiến đấu, Vũ khí & Khiên Giáp (Lv.1 → Lv.5)

* **Quy tắc cốt lõi:** Nhân vật chỉ kích hoạt **1 loại vũ khí duy nhất** tại một thời điểm, mang trên người **tối đa 2 vũ khí** (1 đang cầm + 1 dự phòng). **Nhặt hay bỏ qua vũ khí hoàn toàn tùy người chơi** — mọi màn và Boss đều vượt qua được bằng lối chơi tay không (nhảy dậm đầu + né đòn), vì sát thương dậm đầu tự động tăng theo số Mảnh Ngọc Bội (`2 → 7`).

| Trang bị | Chỉ số Lv.1 → Lv.5 | Hồi chiêu / Đạn | Tổng Xu (Lv.1→5) | Mốc đột phá & Vai trò |
| :--- | :--- | :--- | :--- | :--- |
| **Dậm đầu (Tay không)** | `2 → 7 DMG` | Vô hạn | `0 Xu` | Tự +1 DMG theo mỗi Mảnh Ngọc Bội; đảm bảo không bị kẹt nếu không nhặt vũ khí. |
| **Kiếm Giấy** | `2 → 6 DMG` | `0.26s` · Vô hạn | `2.400 Xu` | Đánh cận chiến nhanh; Lv.3 có sóng gió giấy; Lv.5 chém 3 nhịp phá giáp nhẹ. |
| **Gậy Gỗ** | `2 → 5 DMG` | `0.34s` · Vô hạn | `2.200 Xu` | Tầm đánh rộng, đẩy lùi mạnh và bật nhẹ thêm khi đánh trên không. |
| **Phi Tiêu** | `2 → 5 DMG` | `0.20s` · `15→25` cái | `2.500 Xu` | Bắn ngang nhanh, cắt tơ Nhện và rỉa máu Boss an toàn. |
| **Cung Tên** | `3 → 8 DMG` | `0.42s` · `12→20` tên | `2.700 Xu` | Bắn xiên góc lên cao diệt Nhện/Boss bay. |
| **Bom Giấy** | `5 → 14 DMG` | `0.65s` · `5→9` quả | `3.000 Xu` | Sát thương dồn lớn nhất, phá tường bìa nứt mở phòng xu bí mật. |
| **Khiên Giấy (Giáp)** | `1 → 5 lớp giáp` | i-frame `1.2s` | `3.650 Xu` | Lv.3 tự hồi 1 lớp giáp tại Checkpoint; Lv.5 giảm đòn nặng Boss Khủng còn 1 giáp và tự hồi mỗi 45s. |

* **Tiến hóa ngoại hình Kiri:** Model 3D `KiriRig3D` tự động nâng cấp ngoại hình áo giáp, viền vai vàng/ngọc và mẫu Khiên theo cấp Khiên (Lv.1–2 khiên gỗ tròn bìa cứng → Lv.3–4 khiên viền sắt mạ vàng + cầu vai → Lv.5 khiên hoàng gia khảm Ngọc Bội), đồng thời đổi trực tiếp mô hình vũ khí trên tay phải (Kiếm Giấy, Gậy Gỗ, Phi Tiêu, Cung Tên, Bom Giấy); ảnh chân dung `hero_lv1.png` vẫn dùng cho khung thoại UI.

## 5. Cốt truyện, Màn hình Giới thiệu & Khung Trò Chuyện Mobile

* **Cốt truyện trung tâm:** **Thành phố Gấp Giấy** duy trì ánh sáng nhờ **Viên Ngọc Bội Ánh Sáng** (ghép từ 5 Mảnh Ngọc Bội). **Kiến Trúc Sư Gấp Giấy** dùng Chiếc Kéo Đêm cắt rời 5 Mảnh Ngọc phân tán về 5 quận và đánh thức các mô hình giấy (Cá sấu, Nhện, Quái bùn, Robot Carton) để "làm phẳng" thành phố. Cậu bé đưa thư áo choàng đỏ **Kiri** lên đường vượt 50 màn chơi, thắp sáng các cột đèn đường (Checkpoint), thu hồi 5 Mảnh Ngọc và ghép lại Viên Ngọc Bội Hoàn Chỉnh.
* **Màn hình giới thiệu nhanh (`story_intro.tscn`):** Tự động chạy lần đầu trước khi vào Màn 1 (lưu cờ `has_seen_intro`, có nút **Bỏ qua** và nút **Xem lại cốt truyện** ở Menu Chính), gồm đúng **3 thẻ lật ngắn**:
  1. Viên Ngọc Bội bị cắt thành 5 mảnh (`jade_shards.png`).
  2. Giới thiệu Kiri & sứ mệnh thắp sáng cột đèn (`hero_lv1.png`).
  3. Hành trình 50 màn · 5 Boss Khủng · Nâng cấp Khiên/Vũ khí (`boss_ch1.png`).
* **Bố trí khung trò chuyện trong màn (`StoryBanner`):** Đặt cố định tại 15% phía trên-giữa màn hình (ngay dưới TopBar) để tuyệt đối không che Kiri hay 2 cụm chạm ngón cái; hiển thị ảnh chân dung `54×54` bên trái + tối đa 2 dòng thoại, tự ẩn sau `4.5s` hoặc chạm trực tiếp vào thẻ để tắt nhanh.

## 6. Cấu trúc 50 Màn Chơi (5 Chương × 10 Màn), Boss & Kinh tế Xu

Mỗi màn có thời lượng mục tiêu **> 2 phút và tăng dần lên ~4 phút 30 giây** theo cấu trúc 4 hồi (*Mở màn → Cao trào chướng ngại & quái → Đoạn nghỉ/Checkpoint → Đấu Boss cuối màn*). Thắng **Boss màn 1–9** thưởng Xu để nâng cấp; thắng **Boss Khủng ở Màn 10, 20, 30, 40, 50** thưởng Xu lớn và rơi **1 Mảnh Ngọc Bội**.

| Chương & Màn | Quận & Bầu trời | Boss màn 1–9 (Mini-Boss) | Boss Khủng (Mốc 10) & HP | Mảnh Ngọc Bội & Buff vĩnh viễn | Dòng tiền Xu (Thu / Chi mục tiêu) |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Ch.1 · Màn 1–10** | Công viên Ngoại ô (Bình minh) | Cá Sấu Đuôi Gai | **Màn 10:** Cá Sấu Thiết Giáp Khổng Lồ (`HP 36`) | **Ngọc Gốc Rễ:** +10% tốc độ chạy & giảm lún vũng lầy | `950 Xu` / `750 Xu` |
| **Ch.2 · Màn 11–20** | Phố cổ Bìa cứng (Hoàng hôn) | Cá Sấu Gạch / Nhện Ngói | **Màn 20:** Nhện Chúa Dệt Bìa (`HP 58`) | **Ngọc Dây Nối:** Hút xu tự động trong phạm vi gần | `1.650 Xu` / `1.400 Xu` |
| **Ch.3 · Màn 21–30** | Cống ngầm & Đầm lầy (Chạng vạng) | Cá Sấu Rêu Bùn / Nhện Cống | **Màn 30:** Quái Vật Bùn Giấy (`HP 84`) | **Ngọc Nền Móng:** Giảm 25% thời gian hồi giáp Khiên | `2.450 Xu` / `2.150 Xu` |
| **Ch.4 · Màn 31–40** | Cầu vượt Đêm (Neon & Gió ngược) | Cá Sấu Công Trình / Nhện Drone | **Màn 40:** Robot Carton Khổng Lồ (`HP 115`) | **Ngọc Nhịp Cầu:** Double Jump cao thêm +12% | `3.350 Xu` / `2.950 Xu` |
| **Ch.5 · Màn 41–50** | Tháp Trung tâm (Bão chớp) | Tướng Gấp Giấy / Bộ đôi Giáp | **Màn 50:** Kiến Trúc Sư Gấp Giấy (`HP 160`) | **Ngọc Ánh Sáng:** Ghép đủ Ngọc Bội Hoàn Chỉnh | `4.300 Xu` / `3.800 Xu` |

## 7. Model 3D Khớp Thật (`KiriRig3D`) & Kiến trúc Mã nguồn đã xây dựng

Dự án đã được nâng cấp nhân vật Kiri từ `Sprite3D` phẳng ("chuyển động rối") sang **mô hình 3D cắt giấy có khớp thật (`KiriRig3D`)** bám sát phong cách diorama bìa cứng:

* **Chuyển động thật nhiều khớp (`scripts/player/kiri_rig_3d.gd`):**
  * Hệ khớp đầy đủ: `Pelvis → Torso → Neck/Head (+ chỏm tóc & chớp mắt)` · `ShoulderL/R → ForearmL/R → ShieldSocket/WeaponSocket` · `HipL/R → ShinL/R → FootL/R` · `CapeAnchor → CapeSeg1 → CapeSeg2 → CapeSeg3`.
  * **Chạy thực tế (Biomechanical Run Cycle):** Chu kỳ sải chân 2 khớp (đùi – gối – cổ chân) đồng bộ theo vận tốc ngang thực tế (`velocity.x`), nhấp nhô hông đúng nhịp bước, thân nghiêng trước và xoay ngược vai-hông, kèm bụi giấy mỗi nhịp chạm chân và giảm nhịp khi lội vũng lầy.
  * **Nhảy, Nhảy kép & Tiếp đất:** Tư thế bật nhảy anh hùng (chân trước co gối, chân sau duỗi, khiên chắn trước, kiếm giơ cao), lộn nhào trên không khi Double Jump, tư thế vươn chân chuẩn bị tiếp đất khi rơi, và lò xo nhún gối giảm chấn khi chạm sàn.
  * **Áo choàng đỏ 3 đốt vật lý:** Bay phấp phới tự nhiên theo vận tốc chạy, sức gió lúc rơi và hướng quay đầu; xoay người 3D mượt góc 3/4 hướng camera thay vì lật phẳng 180°.
  * **Hoạt ảnh chiến đấu theo từng vũ khí:** Combo 3 nhịp cho Kiếm/Gậy (chém chéo xuống, chém ngược lên, đâm lao tới + vệt sáng `SlashArc`), động tác ném Phi Tiêu/Bom và kéo Cung riêng biệt.
* **Các module chính đã cài đặt:**
  * `scripts/autoload/game_manager.gd`: Lưu tiến độ (`user://save_data.json`), quản lý 50 màn, Xu, Khiên Lv.1–5, 5 Vũ khí Lv.1–5, 5 Mảnh Ngọc Bội và nạp cảnh bất đồng bộ [`ResourceLoader`](https://docs.godotengine.org/en/stable/classes/class_resourceloader.html).
  * `scenes/ui/main_menu.tscn` & `story_intro.tscn`: Menu Chính chọn 5 Chương × 10 màn, xem tiến độ Ngọc Bội, nâng cấp trang bị và màn hình giới thiệu cốt truyện 3 trang.
  * `scenes/levels/level_01_park.tscn` + `level_controller.gd`: Màn chơi 5 lớp Z hoàn chỉnh, tự động đổi màu bầu trời, lời thoại chương, HP và sprite của cả 5 Boss Khủng theo số màn (`1..50`).
  * `assets/textures/rendered/*.png`: 13 sprite PNG cắt giấy 3D tách nền trong suốt (Kiri 3 cấp giáp, Cá sấu, Nhện, Boss thường, 5 Boss Khủng, 5 Mảnh Ngọc & Ngọc Hoàn Chỉnh).

## 8. Lộ trình triển khai tiếp theo

1. **Giai đoạn 1 — Mở rộng địa hình theo Chunk (Chương 1 · Màn 1–10):** Tạo 15–20 mảnh địa hình mẫu dài ~20 giây (chông, vũng lầy, tường cao, phòng bí mật) ghép thành 10 màn hoàn chỉnh dài >2 phút cho Công viên Ngoại ô.
2. **Giai đoạn 2 — Hoàn thiện hành vi riêng cho 4 Boss Khủng còn lại:** Tách thêm script riêng cho Nhện Chúa (bắn tơ từ trên cao), Quái Bùn (trồi từ đầm lầy gọi cá sấu con), Robot Carton (dậm sóng chấn động + tia đèn pha) và Kiến Trúc Sư (3 pha gấp địa hình).
3. **Giai đoạn 3 — Âm thanh & Đánh bóng Mobile:** Thêm hiệu ứng âm thanh chất liệu giấy (sột soạt khi chạy/lật mặt, xé giấy khi đánh, tiếng xu leng keng, nhạc nền theo 5 quận) và kiểm thử 60 FPS trên thiết bị Android tầm trung.
4. **Giai đoạn 4 — Chuẩn bị Google Play:** Thiết kế App Icon `512×512`, Feature Graphic `1024×500`, ảnh chụp màn hình 5 quận, cấu hình keystore ký số và xuất `.aab` qua `export_presets.cfg`.

## 9. Tài liệu tham khảo chính thức

1. [CharacterBody3D — Godot Engine Documentation](https://docs.godotengine.org/en/stable/classes/class_characterbody3d.html)
2. [Sprite3D — Godot Engine Documentation](https://docs.godotengine.org/en/stable/classes/class_sprite3d.html) & [AnimatedSprite3D](https://docs.godotengine.org/en/stable/classes/class_animatedsprite3d.html)
3. [DirectionalLight3D](https://docs.godotengine.org/en/stable/classes/class_directionallight3d.html) & [3D lights and shadows — Godot Engine Documentation](https://docs.godotengine.org/en/stable/tutorials/3d/lights_and_shadows.html)
4. [GridMap](https://docs.godotengine.org/en/stable/classes/class_gridmap.html) & [MultiMeshInstance3D — Godot Engine Documentation](https://docs.godotengine.org/en/stable/classes/class_multimeshinstance3d.html)
5. [ResourceLoader](https://docs.godotengine.org/en/stable/classes/class_resourceloader.html) & [Change scenes manually — Godot Engine Documentation](https://docs.godotengine.org/en/stable/tutorials/scripting/change_scenes_manually.html)
6. [Metadata & Store Listing Guidelines — Google Play Console Help](https://support.google.com/googleplay/android-developer/answer/9898842?hl=en)
