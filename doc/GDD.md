# Self_study — Game thẻ bài roguelike nấu ăn

> Một game thẻ bài lấy cảm hứng từ Balatro, nhưng thay poker bằng **nấu ăn**:
> ghép nguyên liệu thành món để gánh điểm, mua thẻ trợ giúp (Item/Joker) giữa các màn,
> đấu boss có luật riêng.

- Engine: Godot 4.4 (GDScript) | Thể loại: 2D, UI-driven
- Tài liệu chuẩn: file này. Phụ lục: `BALANCE.md` (số cân bằng), `DECISIONS.md` (quyết định đã chốt)
- Cập nhật gần nhất: 2026-12-02

---

## 0. Mục lục

- [1. Design Pillars](#1-design-pillars)
- [2. Core Loop](#2-core-loop)
- [3. Systems](#3-systems)
- [4. Content Spec](#4-content-spec)
- [5. UI/UX](#5-uiux)
- [6. Trạng thái phát triển](#6-trạng-thái-phát-triển)
- [7. Đường cong độ khó](#7-đường-cong-độ-khó)
- [8. Glossary](#8-glossary)
- [9. Câu hỏi đang treo](#9-câu-hỏi-đang-treo)

---

## 1. Design Pillars

### P1. "Nấu" phải đọc được, không phải may mắn
Người chơi phải nhìn 5 lá và **tự suy ra** ra món nào, không phải xoay vòng may mắn.
→ Bài test: nếu 2 người chơi cùng bộ bài 7 lá, họ có chọn giống nhau không? Nếu không → hỏng.

### P2. Lá rác không tồn tại
Mọi ingredient đều phải dùng được trong ít nhất 1 món **đang mở khóa từ đầu**.
→ Bài test: lá nào trong 7 lá không nằm trong bất kỳ món nào? Loại hoặc thêm món.

### P3. Chiến thuật đến từ *cách chơi lá*, không từ *con số may*
Mult cao trên lá giá trị thấp (Salt/Chili) > điểm cao trên lá rẻ.
→ Bài test: nếu đổi toàn bộ base_score, game có đổi cách chơi không?

### P4. Mỗi lượt chơi phải có lý do
Không có lượt chơi nào là "chơi cho xong". Có 1 món ngon → đáng chơi.

---

## 2. Core Loop

### 2.1. Mô tả tổng quan

Một dự án game Roguelite Deckbuilder nơi người chơi chế tạo món ăn từ thẻ nguyên liệu.
Từ bộ bài nguyên liệu, người chơi mỗi màn (stage) chọn tối đa 5 lá đánh ra, hệ thống
**tự động ghép** các lá đó thành các món (recipe) để tính điểm. Đạt điểm mục tiêu của
màn → vào Shop mua Item (trợ giúp kiểu Joker), mở khóa/nâng cấp công thức, thêm hoặc
bớt lá trong bộ bài, rồi chuyển sang stage tiếp theo với mục tiêu cao hơn. Cứ 3 stage
một boss xuất hiện kèm một quy tắc xấu (mất lượt, phạt thịt, đánh thuế món bò…).
Run vô hạn: càng đi xa, mục tiêu càng lớn; năng lực người chơi tăng nhờ item,
cấp công thức và chỉnh sửa bộ bài.

### 2.2. Sơ đồ vòng lặp

```
┌────────────────────────────── RUN (vô hạn) ──────────────────────────────┐
│                                                                          │
│   STAGE (stage N)                                                       │
│   ├─ Start: xáo bộ bài, rút 7 lá; nếu N % 3 == 0 → boss kích hoạt      │
│   ├─ 4 lượt Play: chọn ≤5 lá → "nấu" → điểm cộng dồn                  │
│   │        (3 lượt Discard: bỏ ≤5 lá, lá bỏ KHÔNG dùng lại trong stage)│
│   ├─ Điểm ≥ target → THẮNG ──────────┐                                  │
│   └─ Hết lượt chưa đủ điểm → THUA    │                                  │
│                                       ▼                                  │
│   SHOP (giữa các stage)                                                   │
│   ├─ Mua Item (3 ô ngẫu nhiên, reroll được)                              │
│   ├─ Mua 1 gói Công thức (chọn 1/3 → mở khóa hoặc +1 cấp)              │
│   ├─ Mua 1 gói Nguyên liệu (chọn 1/3 → thêm lá vào bộ bài)              │
│   ├─ Mua 1 lần Xóa lá (chọn 1/3 lá → bớt khỏi bộ bài vĩnh viễn)        │
│   └─ Nhận tiền thưởng → sang STAGE N+1 (quay đầu vòng)                  │
└──────────────────────────────────────────────────────────────────────────┘
```

### 2.3. Các chỉ số cốt lõi

| Chỉ số | Giá trị | Nguồn trong code |
|---|---|---|
| Bộ bài khởi đầu | 8 loại × 5 lá = 40 lá | `GameManager._build_starter_deck()` |
| Tay bài tối đa | 7 lá mặc định | `MatchManager.max_hand_size` |
| Số lá chọn được mỗi lượt | 5 | `HandManager.max_select` |
| Lượt Play / stage | 4 | `MatchManager.start_new_stage()` |
| Lượt Discard / stage | 3 | `MatchManager.start_new_stage()` |
| Rút bù mỗi lần | tối đa 8 lá mặc định | `MatchManager.start_new_stage()` đặt `maximum_draw_card = 8` |
| Vàng khởi điểm | 4 | `GameManager.start_new_run()` |
| Item trang bị tối đa | 5 | `GameManager.max_active_items` |
| Boss | cứ mỗi stage thứ 3 | `StageManager._setup_stage_rules()`; stage nội bộ 0-based |
| Màn hình khởi động | Main Menu | `project.godot` → `scenes/MainMenu.tscn` |

---

## 3. Systems

> Mỗi hệ thống viết ở mức **luật chơi** — người đọc phải chơi được mà không mở code.

### 3.1. Ghép món (Recipe matching)

Người chơi **chỉ chọn nguyên liệu**, không chọn món. Hệ thống tự quyết định nấu thành
món nào. Đây là quyết định đã chốt (D-01 trong `DECISIONS.md`):

- Sau khi chọn ≤5 lá và bấm Play, hệ thống lấy danh sách **món đã mở khóa** (unlocked).
- Mỗi vòng lặp: thử khớp từng món với các nguyên liệu còn lại; chọn món cho điểm
  `score × (1 + mult)` lớn nhất; tiêu thụ đúng nguyên liệu món đó; lặp lại.
- Nguyên liệu không khớp được món nào → **bỏ, không tính điểm** (không có "món rác").
- Một món yêu cầu đúng số nguyên liệu liệt kê trong công thức (mỗi loại đúng 1).

**Bảng luật:**

| Điều kiện | Kết quả |
|---|---|
| Tay có đủ nguyên liệu của 1 món đã mở khóa | Nấu được món đó |
| Tay có đủ nguyên liệu của 2 món | Hệ thống chọn 2 món (nếu nguyên liệu không chồng nhau) hoặc 1 món cho điểm cao nhất |
| Nguyên liệu thừa không khớp món nào | Bỏ, không tính điểm |
| Món chưa mở khóa (locked) | Không được ghép — phải mở khóa ở Shop trước |

Ví dụ: tay `[Beef, Chicken, Cabbage, Rice, Salt]` với toàn bộ món đã mở khóa khởi đầu
→ hệ thống chọn **Super Disk** (beef+chicken+cabbage+rice), lá Salt còn lại bị bỏ.

> ⚠️ Chi tiết kỹ thuật: trường `min_ingredient` / `max_ingredient` trong `RecipeData`
> đang được khai báo nhưng **chưa được dùng** trong bộ ghép món — xem mục 6.

### 3.2. Điểm & hệ số

Mỗi lượt Play tạo **một pipeline duy nhất** chứa các trigger từ toàn bộ món được nấu và
các item. Sau khi pipeline hoàn tất, điểm của lượt được tính một lần:

```
Điểm lượt Play = (Σ score của tất cả trigger) × final_mult
final_mult khởi đầu = 1.0
   • Trigger thường (x_mult = false) → cộng dồn: final_mult += trigger.mult
   • Trigger nhân (x_mult = true)    → nhân dồn:  final_mult *= trigger.mult
```

**Quan trọng:** không tính `(score × mult)` riêng cho từng món rồi cộng các món lại.
Mọi score và mult từ ingredients, recipes và items cùng đóng góp vào một tổng score
và một `final_mult` chung cho lượt Play.

| Thành phần | Góp vào pipeline |
|---|---|
| Mỗi nguyên liệu được dùng trong món | `IngredientInstance.get_score()` = `base_score + state["bonus_score"]`; nguyên liệu thừa không vào pipeline |
| Mỗi món (recipe) | Score = `RecipeDB.calculate_score(recipe)`; mult = `RecipeDB.calculate_mult(recipe)`; đều cộng vào pipeline chung |
| Item (Joker) | Trigger từ `on_play`, `on_ingredient_scored`, `on_recipe_scored`; score/mult theo kết quả hook |

**Thứ tự pipeline trong lượt Play:**
1. `on_play` của các item, trước ghép món.
2. Với từng món theo thứ tự ghép: từng ingredient được dùng và hook `on_ingredient_scored` của item chạy ngay sau ingredient tương ứng.
3. Trigger recipe, rồi hook `on_recipe_scored` của item.
4. Sau khi pipeline xây xong, tính `(Σ score) × final_mult` một lần.

Recipe matching dùng `crafted_count` để ưu tiên món đã nấu nhiều; khi bằng nhau, ưu tiên
recipe mult cao hơn. Đây là quy tắc chọn món, độc lập với việc tính điểm cuối: recipe
được chọn vẫn góp trigger vào pipeline toàn lượt.

- **Cấp công thức**: mỗi lần mua gói Công thức mà ra đúng món đó (đã mở khóa) → +1 cấp.
- **Meta effects** (`add_money`, `add_plays`, `add_discards`, `max_interest_gold`,
  `set_max_draw`, `discard_random_cards`, `set_max_hand_size`, `downgrade_recipe`)
  không phải điểm. ScoringSystem tổng hợp meta effects trong kết quả lượt;
  `MatchManager.apply_meta_effects()` thực thi theo nhịp trigger trong lúc trình diễn
  pipeline. Hook lifecycle riêng như `on_stage_start` / `on_discard` cũng chuyển meta
  effects qua MatchManager, không đưa chúng vào pipeline tính điểm.
  Mỗi loại effect được đăng ký trong bảng `MatchManager.effect_handlers`
  (nơi duy nhất — P4): `add_money`, `max_interest_gold`, `add_plays`, `add_discards`,
  `set_max_draw`, `discard_random_cards`, `set_max_hand_size`, `downgrade_recipe`.
  Lưu ý: `set_max_draw` và `set_max_hand_size` nhận **giá trị tuyệt đối**
  (đặt lại), khác với `add_plays` / `add_discards` (cộng/dịch chuyển).

### 3.3. Bộ bài, tay bài, lượt chơi

- **Bộ bài (deck)**: danh sách lá sở hữu của người chơi (khởi điểm 40 lá, xem 2.3).
  Shop có thể thêm hoặc bớt lá vĩnh viễn.
- **Mỗi stage**: xáo bộ bài thành Draw pile. Rút 7 lá mặc định (hoặc 6 khi boss
  The Crammer áp dụng `set_max_hand_size`).
- **Play** (4 lượt cơ bản): chọn ≤5 lá → hệ thống nấu (3.1) → cộng điểm vào màn.
  Tay bài được rút bù với giới hạn `maximum_draw_card = 8` mặc định; boss The Miser
  đặt giới hạn này thành 3. Item có thể thay đổi số Play.
- **Discard** (3 lượt cơ bản): chọn ≤5 lá bỏ đi. **Lá bỏ vào discard pile và KHÔNG được
  dùng lại trong stage đó** theo luật D-02; implementation hiện vẫn giữ lá trong
  `full_deck` và chỉ không rút lại trong draw pile hiện tại, nên sang stage sau lá
  xuất hiện lại. Item/boss có thể thay đổi số Discard. Tay bài cũng được rút bù.
- Boss The Starver có thể bỏ thêm 2 lá ngẫu nhiên sau mỗi Play.
- Không có cơ chế trộn discard pile vào draw pile **trong cùng stage** (khác Balatro).
- Thắng: điểm màn ≥ target (3.7). Thua: hết lượt Play mà chưa đạt.

### 3.4. Item (Joker)

Item là thẻ trợ giúp, mua ở Shop, **tối đa 5 thẻ đang trang bị** (D-04). Người chơi có
thể **bán** item bất cứ lúc nào (khay item trong Match lẫn Shop) với giá
`max(1, price / 2)` (`ItemCard._calculate_sell_price()`). Mỗi item
được kích hoạt qua các **hook** (điểm cài vào pipeline) và trả về kết quả
(triggered hay không, score/mult/meta effect nào):

| Hook | Thời điểm kích hoạt | Vài vai trò |
|---|---|---|
| `on_stage_start` | Khi stage bắt đầu (1 lần) | meta effects qua `MatchManager`, không vào pipeline điểm |
| `on_play` | Mỗi lượt Play, **trước khi ghép món** (trigger nằm đầu pipeline) | score/mult vào pipeline điểm |
| `on_ingredient_scored` | Mỗi nguyên liệu được dùng vào món (lần lượt theo ingredient) | score/mult vào pipeline điểm |
| `on_recipe_scored` | Mỗi món được nấu ra | score/mult vào pipeline điểm |
| `after_match` | Kết thúc stage, **chỉ khi thắng** (`_win_stage`) | meta effects, không vào pipeline điểm |
| `on_discard` | Mỗi lần bấm Discard, sau khi giảm `GameManager.discards_left` | meta effects qua `MatchManager`, không vào pipeline điểm |

> `on_play`/`on_ingredient_scored`/`on_recipe_scored` là các hook **scoring** —
> kết quả của chúng (score, mult, x_mult) được tính trong pipeline của lượt Play.
> `on_stage_start`/`after_match`/`on_discard` là các hook **lifecycle** — chỉ chuyển
> meta effect (tiền, lượt, interest) qua `MatchManager.apply_meta_effects()`, không
> tác động trực tiếp đến điểm của lượt.

Item đặc biệt: **Boss** (mục 3.5) cũng là item nhưng chỉ trang bị tạm trong stage
boss, không mua ở Shop.

### 3.5. Boss

- Mỗi stage có số thứ chia hết cho 3 (stage 3, 6, 9, …) → boss xuất hiện (D-03).
  (Ghi chú: stage được đánh số 0-based trong code; "stage thứ 3" ở đây là stage
  nội bộ có index `current_stage + 1` chia hết cho 3.)
- Boss được **roll bằng cách lấy tuần tự từ `boss_pool` (đã shuffle), không trùng
  trong cùng một run**. `StageManager.start_new_run()` khai báo **7 boss** trong pool
  (bảng dưới) → đủ **21 stage**; trong thư mục có **8 file `.tres`** boss, riêng
  `boss_beeftax` (Beef Tax) hiện **không nằm trong pool** → khi pool cạn thì không
  có boss nữa (nợ nội dung, mục 6/9).
- Boss = item đặc biệt (`is_boss = true`) gắn tạm vào màn trong stage boss;
  luật của boss chạy qua hook như item thường, không mua ở Shop, không chiếm
  5 suất item (D-10).

| Boss (id) | Tên | Hook | Luật |
|---|---|---|---|
| `boss_fatigue` | Fatigue | on_stage_start | **−1 lượt Play và −1 lượt Discard** (meta `add_plays` + `add_discards`) |
| `boss_vegetarian` | Vegetarian | on_ingredient_scored | Mọi lá **Beef / Chicken** ×0 mult (`x_mult = true`) — thịt làm mult cả lượt bằng 0 |
| `boss_beefTax` | Beef Tax | on_recipe_scored | Mỗi món Beef Steak: **−5 vàng** |
| `boss_discard_random` | The Starver | on_play | Mỗi lượt Play: bỏ ngẫu nhiên **2 lá** trong tay (meta effect `discard_random_cards`) |
| `boss_downgrade_recipe` | The Spoiler | on_recipe_scored | Giảm **1 cấp** mọi món đang trên cấp 1 sau mỗi lần phục vụ (meta effect `downgrade_recipe`) |
| `boss_ingredient_tax` | The King | on_ingredient_scored | Mất **1 vàng / mỗi lá được dùng** |
| `boss_limit_draw` | The Miser | on_stage_start | Rút bù tối đa **3 lá** (meta effect `set_max_draw`) |
| `boss_limit_hand_size` | The Crammer | on_stage_start | Tay bài giảm còn **6 lá** (meta effect `set_max_hand_size`) |

> Meta effect của boss (cũng như của item) được thực thi qua
> `MatchManager.effect_handlers` — bảng đăng ký effect duy nhất (P4).
> Lưu ý: `set_max_draw` và `set_max_hand_size` nhận **giá trị tuyệt đối**,
> khác với `add_plays` / `add_discards` (cộng dồn).

### 3.6. Kinh tế (vàng, shop, reroll)

| Nguồn / Chi | Số | Ghi chú |
|---|---|---|
| Vàng khởi điểm | 4 | `GameManager.start_new_run()` — đang ở mức test, xem §9 |
| Thưởng thắng stage | 3–5 | `StageManager.get_stage_reward()` = `(index nhóm % 3) + 3` (stage 0,3,6…→3; stage 1,4,7…→4; stage 2,5,8…→5) |
| Lãi (interest) | `vàng ÷ 5`, trần 5 | trần tăng được bằng effect `max_interest_gold` |
| Bán item | `max(1, price / 2)` vàng | bất cứ lúc nào, từ khay item (Match lẫn Shop) — `ItemCard._calculate_sell_price()` |
| Item (thẻ trợ giúp) | 3 ô / stage, giá theo `ItemData.price` (5 hoặc 10) | không mua trùng item đang có; chặn mua khi đã đủ 5 item |
| Reroll kệ Item | 5, +1 mỗi lần reroll | trong cùng stage; mỗi lần reroll cũng reset stock 2 gói recipe/ingredient |
| Gói Công thức | 5, 1 lần / stage | chọn 1/3 món → mở khóa hoặc +1 cấp |
| Gói Nguyên liệu | 5, 1 lần / stage | chọn 1/3 lá → thêm vào bộ bài |
| Xóa lá | 5, 1 lần / stage | chọn 1/3 lá trong bộ bài → bớt vĩnh viễn; bộ bài phải >3 lá |

Rarity (trọng số rơi ở kệ item): Common 80, Uncommon 15, Rare 3, Legendary 2
(`ItemDB._get_rarity_weight()`). Hiện chỉ có 1 item rarity 2 (`rice_accumlator`),
còn lại đều rarity 1 → kệ shop gần như không có biến thiên rarity.

### 3.7. Điều kiện thắng / thua & tiến trình màn

- **Thắng stage**: điểm màn ≥ target → nhận tiền (3.6) → màn Stage Clear → chuyển
  sang màn Shop (`ShopScence.tscn`).
- **Thua run**: hết lượt Play chưa đạt target → màn Game Over (`GameOverUI`), có
  nút "New Run" (quay lại `MatchManager.tscn`, chạy `GameManager.start_new_run()`)
  và "Main Menu" (về `MainMenu.tscn`).
- **Vô hạn**: không có "stage cuối". Target mỗi stage lấy theo bảng 9 nhóm trong
  `BALANCE.md` (phủ stage 1–27); từ stage 28 trở đi nhân thêm hệ số (D-05, giá trị TBD).
- **Vô hạn**: không có "stage cuối". Target mỗi stage lấy theo bảng 9 nhóm trong
  `BALANCE.md` (phủ stage 1–27); từ stage 28 trở đi nhân thêm hệ số (D-05, giá trị TBD).

---

## 4. Content Spec

> Mục "đầu tư" nhất: biến việc thêm ingredient/recipe/item thành việc tự thực hiện được.

### 4.1. Thêm một Ingredient

Tạo file `.tres` trong `resources/ingredients/` (type `IngredientData`).

**Bắt buộc:**
`ingredient_id` (snake_case, dùng làm key ghép món), `display_name`, `base_score`,
`icon_texture`.

**Quy tắc số:**
- `base_score` khởi điểm hiện hành: 8–30 (xem bảng 4.4.1). Lá "gia vị" thấp
  (Salt/Chili/Rice ≈ 8–12), lá "chính" cao (Beef = 30).
- `rarity`: khai báo cho tương lai, hiện chưa dùng ở đâu (ingredient không có rarity
  thực tế — gói nguyên liệu chọn đều như nhau).

**Ràng buộc:**
- Không được có ingredient mà **không một món đã mở khóa nào** dùng đến (Pillar P2).
- ID phải khớp với chỗ dùng trong `RecipeData.required_ingredients`.

### 4.2. Thêm một Recipe

Tạo file `.tres` trong `resources/recipes/` (type `RecipeData`).

**Bắt buộc:**
`recipe_id`, `recipe_name`, `required_ingredients` (mảng IngredientData, mỗi loại 1),
`base_score`, `base_mult`, `bonus_score_per_level`, `bonus_mult_per_level`,
`default_unlocked`.

**Quy tắc số:**
- `base_score` tăng theo số nguyên liệu: 2 nguyên liệu ≈ 16–35, 3 ≈ 35–40,
  4 ≈ 55–90 (Gourmet Meal là ngoại lệ: 5 nguyên liệu, base 90, mult 0).
- `base_mult` ≈ 0.0–1.0; món ít nguyên liệu thường mult cao hơn (compensate),
  món nhiều nguyên liệu thường mult thấp hơn.
- Giá trị món ước tính = `(base_score + Σ base_score nguyên liệu) × (1 + base_mult)`
  — xem bảng "Giá trị món (lv1)" trong `BALANCE.md`.
- `default_unlocked = true` cho 9 món khởi đầu (bảng 4.4.2); món còn lại mở ở Shop.

**Ràng buộc:**
- Chỉ dùng ingredient đã tồn tại trong `resources/ingredients/`.
- Phải cân bằng được với mục tiêu stage đang mở (stage 1–3 với 9 món unlock sẵn).
- Bộ recipe hiện tại (14 món) là **prototype tạm thời** chuẩn bị được thay thế
  bằng bộ theo archetype — xem mục 9.

### 4.3. Thêm một Item

**Các bước:**
1. Tạo `.tres` trong `resources/items/` (type `ItemData`): `item_id`, `display_name`,
   `description`, `rarity`, `price`, và trỏ `logic_script` tới script dưới đây.
   Item boss thêm `is_boss = true`.
2. Viết script ở `scripts/items/`, `extends ItemInstance`, override các hook cần
   (3.4) và trả `TriggerResult` (đã `triggered = false` khi không kích hoạt).
3. Xong. `ItemDB` tự nạp item mới khi game khởi động (quét thư mục `.tres`).

**Ràng buộc:**
- Không được sửa `ScoringSystem` / `MatchManager` (Pillar P4). Effect mới cho hệ thống
  → thêm vào `effect_handlers` của MatchManager (nơi duy nhất đăng ký effect).
- Item thường phải để `rarity` trong 1–4 và giá theo bảng Shop; boss để `is_boss`.

### 4.4. Bảng nội dung hiện tại

> Sinh tay từ các file `.tres` lúc 2026-07-07. Khi thêm nội dung, cập nhật bảng này
> (đề xuất: làm `tools/dump_content.gd` để sinh tự động — mục 6).

#### 4.4.1. Ingredient (8)

| id | Tên | score | mult | rarity | Ghi chú |
|---|---|---|---|---|---|
| beef | Beef | 30 | – | 1 | lá "chính" đắt nhất |
| cabbage | Cabbage | 18 | – | 1 | |
| chicken | Chicken | 20 | – | 1 | bò + gà = 2 "thịt" (liên quan boss Vegetarian) |
| egg | Egg | 20 | – | 1 | duy nhất có món 2 trứng (Omelette) |
| chili | Chili | 8 | – | 1 | lá gia vị |
| rice | Rice | 12 | – | 1 | |
| salt | Salt | 12 | – | 1 | |
| tomato | Tomato | 15 | – | 1 | |

#### 4.4.2. Recipe (14 — bộ nội dung tạm thời, xem §9)

> **Lưu ý:** đây là bộ recipe **prototype hiện hành**, đang chạy trong game,
> **chưa phải** bộ recipe chính thức. Việc tái thiết kế toàn bộ recipe/ingredient
> (đổi điểm, nhóm archetype) đang được chuẩn bị — xem §9 "Câu hỏi đang treo".

| id | Tên | Nguyên liệu | base_score | base_mult | Giá trị món (lv1) | Mở khóa |
|---|---|---|---|---|---|---|
| beef_steak | Beef Steak | beef+chili | 25 | 0.5 | 94.5 | ✅ |
| beef_stew | Beef Stew | beef+tomato+salt | 40 | 0.7 | 164.9 | 🔒 |
| chicken_fried_rice | Chicken Fried Rice | chicken+chili+salt | 35 | 0.6 | 120 | 🔒 |
| chili_chicken | Chili Chicken | chicken+chili | 30 | 0.8 | 104.4 | 🔒 |
| chili_salt | Chili Salt | salt+chili | 20 | 1.0 | 80 | ✅ |
| fresh_salad | Fresh Salad | tomato+cabbage | 20 | 0.4 | 74.2 | ✅ |
| garden_salad | Garden Salad | tomato+chicken+salt+cabbage | 55 | 0.8 | 216 | 🔒 |
| gourmet_meal | Gourmet Meal | beef+cabbage+chicken+rice+egg | 90 | 0.0 | 190 | ✅ |
| grilled_chicken | Grilled Chicken | chicken+salt | 22 | 0.5 | 81 | ✅ |
| kimchi | Kimchi | cabbage+chili | 20 | 0.4 | 64.4 | ✅ |
| meat_meat | Meat Meat | beef+chicken | 75 | 0.5 | 187.5 | 🔒 |
| omelette | Omelette | egg+egg | 25 | 0.5 | 97.5 | ✅ |
| salted_rice | Salted Rice | rice+salt | 16 | 1.0 | 80 | ✅ |
| super_disk | Super Disk | beef+chicken+cabbage+rice | 55 | 0.8 | 243 | ✅ |

> ("Giá trị món (lv1)" = `(base_score + Σ base_score nguyên liệu) × (1 + base_mult)`,
> với base_score nguyên liệu: beef 30, chicken 20, egg 20, cabbage 18, tomato 15,
> rice 12, salt 12, chili 8 — xem 4.4.1.)
>
> 9 món ✅ mở khóa từ đầu, 5 món 🔒 phải mở ở Shop. `omelette` có `rarity = 2`
> (trường `rarity` của recipe chưa được dùng ở đâu — xem §6). Chênh lệch giữa
> các món đã unlock khá lớn: Super Disk = 243 vs Kimchi = 64 — xem 4.5.

#### 4.4.3. Item thường chính thức (18)

> Giá theo `ItemData.price` trong từng file `.tres`; rarity theo `ItemData.rarity`.

| id | Tên | Rarity | Giá | Hook | Hiệu ứng |
|---|---|---|---|---|---|
| beef_lover | Beef Lover | 1 | 10 | on_ingredient_scored | +8 score cho mỗi lá Beef (dùng `display_name == "Beef"`) |
| beef_steak_master | Beaf Steak Master | 1 | 10 | on_recipe_scored | **×2 mult** (x_mult) cho mỗi món Beef Steak |
| meatt | Meatt | 1 | 10 | on_recipe_scored | **+2 mult** (cộng) cho mỗi món Beef Steak |
| fork | Fork | 1 | 10 | on_stage_start | +1 lượt Discard (meta `add_discards`) |
| spoon | Spoon | 1 | 5 | on_stage_start | +1 lượt Play (meta `add_plays`) |
| rice_accumlator | Rice Accumlator | 2 | 5 | on_play + on_ingredient_scored | Cộng dồn số lá Rice qua các lượt; khi state `rice_count > 2`: **+8.8 mult** (hook `on_play` hiện chỉ trigger rỗng, phần thưởng chạy ở `on_ingredient_scored` — xem §6) |
| papper_clip | Papper Clip | 1 | 5 | on_play | **+30 score × số lượt Discard còn lại** |
| last_chance | Last Chance | 1 | 5 | on_play | **+15 mult** khi lượt Play mà không còn lượt Discard (`discards_left <= 0`) |
| protein_boost | Protein Boost | 1 | 5 | on_ingredient_scored | +30 score cho mỗi lá **Beef / Chicken / Egg** được dùng |
| vegetarian_cookbook | Vegetarian Cookbook | 1 | 5 | on_ingredient_scored | +8 mult cho mỗi lá **Tomato / Cabbage / Chili** được dùng |
| butcher_charm | Butcher's Charm | 1 | 5 | on_ingredient_scored | +3 mult mỗi khi nấu một lá Beef |
| savoy_secret | Savoy's Secret | 1 | 5 | on_ingredient_scored | +3 mult mỗi khi nấu một lá Cabbage |
| coop_keeper | Coop Keeper | 1 | 5 | on_ingredient_scored | +3 mult mỗi khi nấu một lá Chicken |
| scrambled_soul | Scrambled Soul | 1 | 5 | on_ingredient_scored | +3 mult mỗi khi nấu một lá Egg |
| peppercorn_perk | Infernal Chili | 1 | 5 | on_ingredient_scored | +3 mult mỗi khi nấu một lá Chili |
| grain_of_fortune | Grain of Fortune | 1 | 5 | on_ingredient_scored | +3 mult mỗi khi nấu một lá Rice |
| salt_of_earth | Salt of the Earth | 1 | 5 | on_ingredient_scored | +3 mult mỗi khi nấu một lá Salt |
| vine_ripened | Vine Ripened | 1 | 5 | on_ingredient_scored | +3 mult mỗi khi nấu một lá Tomato |

*(Các item `+3 Mult theo nguyên liệu` dùng `ingredient_id` để so khớp, khác
`beef_lover` so theo `display_name`.)*

#### 4.4.4. Boss resource hiện có (8), pool đang dùng (7)

| id | Tên | Hook | Hiệu ứng |
|---|---|---|---|
| boss_fatigue | Fatigue | on_stage_start | −1 lượt Play **và** −1 lượt Discard (meta `add_plays`/`add_discards`) |
| boss_vegetarian | Vegetrarian | on_ingredient_scored | Beef/Chicken ×0 mult (`x_mult = true`) |
| boss_beefTax | Beef Tax | on_recipe_scored | −5$ mỗi món Beef Steak (meta `add_money`) |
| boss_discard_random | The Starver | on_play | Bỏ 2 lá ngẫu nhiên khỏi tay mỗi lượt Play (meta `discard_random_cards`) |
| boss_downgrade_recipe | The Spoiler | on_recipe_scored | Hạ 1 cấp món được phục vụ (meta `downgrade_recipe`) |
| boss_ingredient_tax | The King | on_ingredient_scored | −1$ mỗi lá được dùng (meta `add_money`) |
| boss_limit_draw | The Miser | on_stage_start | Rút bù tối đa 3 lá (meta `set_max_draw`) |
| boss_limit_hand_size | The Crammer | on_stage_start | Tay bài còn 6 lá (meta `set_max_hand_size`) |

> Boss có `is_boss = true` nên `ItemDB.get_random_items()` loại trừ khỏi kệ shop;
> chúng chỉ được `StageManager` trang bị tạm qua `equipped_items` (D-10).
> `boss_fatigue` thực ra dùng **cả hai** meta effect (−1 Play và −1 Discard).

#### 4.4.5. Development-only content (nội dung thử, không phải item chính thức)

> Các item dưới đây là nội dung test, **không phải** một phần của nội dung chính.
> Chúng hiện vẫn tồn tại trong `resources/items/` và có thể rơi vào kệ shop
> (chưa bị loại trừ) — cân nhắc xóa hoặc đóng riêng, xem §9.

| id | Tên | Hook | Ghi chú |
|---|---|---|---|
| goldtest1 | Gold1 | on_ingredient_scored | +1$ mỗi lá Beef *(test)* |
| goldtest2 | Gold2 | on_recipe_scored | +3$ mỗi món Beef Steak *(test)* |
| goldtest3 | Gold3 | after_match | +3$ khi thắng stage *(test)* |

Ngoài ra, `scripts/items/test_BeefBonusItem.gd` tồn tại nhưng **không có** file
`.tres` chỉ tới nó (không nằm trong pool shop), chỉ dùng để tham khảo.

#### 4.5. Ghi chú cân bằng nhanh

- Bộ content hiện tại là prototype: 9 recipe mở khóa đầu run, 5 recipe mở ở Shop;
  `Super Disk` (243) và `Gourmet Meal` (190) tạo khoảng cách lớn so với `Kimchi`
  (64.4) và `Fresh Salad` (74.2).
- Các item tăng Mult theo từng ingredient (+3 mỗi lá) đã tạo sẵn các hướng chuyên
  ingredient, nhưng recipe hiện tại chưa được thiết kế lại đồng bộ theo archetype.
- `meatt` và `beef_steak_master` cùng nhắm Beef Steak, nhưng một item cộng Mult
  (x2 additive), item kia nhân Mult (x2 multiplicative); đây là hai hiệu ứng khác nhau,
  cần cân bằng lại sau khi chốt bộ recipe mới.
- `Rice Accumlator` đang lưu state số Rice từ lượt trước và trả +8.8 Mult khi state
  vượt 2; hook `on_play` tạo trigger rỗng, phần thưởng thực tế phát ra ở hook ingredient.
- 3 item `goldtest*` là development-only, không tính vào content chính.

---

## 5. UI/UX

> D-07 (chỉ liệt kê màn hình) đã được vượt qua: các màn dưới đây đều đã có
> scene + script. Layout chi tiết hiện do bản thân `.tscn` quy định, GDD chỉ
> ghi mức "có gì / ai dùng nó".

| Màn | Scene | Trạng thái | Thành phần chính |
|---|---|---|---|
| Main Menu | `scenes/MainMenu.tscn` (`scripts/system/MainMenu.gd`) | ✅ đã có (nền tảng) | Logo, **Play** (vào `MatchManager.tscn`), **Exit**. Nút **Continue** (chỉ hiện khi có file `user://savegame.save`) và **Settings** đã có khung UI nhưng **chưa có logic** — để phát triển sau này. Main scene của project là màn này. |
| Màn chơi (Match) | `scenes/MatchManager.tscn` | ✅ đã có UI | Tay bài bố cục hình cung (`HandManager.update_hand_layout`), nút **Play/Discard** (`ActionButton` hiện đếm lượt), HUD (`GameHud`: điểm/target/reward, stage, tên + ảnh boss, vàng, đếm play/discard), **ActiveMenuUI** (danh sách recipe đã unlock, highlight xanh + đẩy lên đầu các món chế tạo được với tay đang chọn — `ActiveMenuUI._sort_recipe_rows`), **DeckViewerUI** (xem deck/draw, đếm lá), **ItemTrayUI** (khay item n/5, bán item, hiệu ứng "rung" khi trigger), **ScoringStageUI** (lá bay lên, biến lá thành dish, trình diễn trigger theo pipeline), nút xem deck. |
| Kết stage (thắng) | `StageClearUI` (kèm màn Match) | ✅ đã có | Tổng kết: điểm / target / số món đã nấu, vàng nhận (thưởng base + lãi + item after-match), nút Continue → sang Shop. |
| Thua (Game Over) | `GameOverUI` (kèm màn Match) | ✅ đã có | Tiêu đề "SERVICE n - <BOSS>", thống kê run (nước serve tốt nhất, số lá đã đánh/bỏ/mua/reroll), nút **New Run** (về `MatchManager.tscn`) và **Main Menu** (về `MainMenu.tscn`). |
| Màn Shop | `scenes/ShopScence.tscn` (`ShopUI.gd` + `ShopShelfUI`) | ✅ đã có | Kệ 3 ô item + ô dịch vụ (Recipe pack / Ingredient pack / Card removal / Reroll) — `ShopShelfUI` vẽ từ `ShopManager.current_shop_items`; draft overlay "chọn 1 trong 3" khi mở gói; HUD chế Shop (ẩn khối điểm/lượt, hiện stage info); bán item ngay trong Shop; nút về màn Match (stage tiếp). |
| Âm thanh | Autoload `AudioManager` | ✅ đã có | BGM tự phát khi mở game; SFX: chọn/bỏ chọn lá, trigger, dish, slide, discard, nút, mua/bán item, thắng stage, mở deck. |

**Luật trạng thái UI:**
- `MatchManager.MatchState`: `INIT / DRAWING / WAIT_FOR_INPUT / PROCESSING / GAME_OVER`.
  Input chọn lá / bấm Play / Discard chỉ mở ở `WAIT_FOR_INPUT`; `MatchManager`
  chặn phía logic, tay bài khoá click khi đang minimize (`HandManager._is_minimized`).
- `ShopManager.ShopState`: `BROWSING / DRAFTING_RECIPE / DRAFTING_INGREDIENT / REMOVING_CARD`.
  Mua/reroll chỉ được ở `BROWSING`; mở gói → state draft (chọn hoặc bỏ qua, nút
  skip = bỏ tiền mà không nhận) rồi về `BROWSING`.
- Tay bài & Active Menu xuất hiện ở **cả hai** màn Match và Shop (cùng node
  `ActiveMenuUI`, `DeckViewerUI`, `ItemTrayUI`), HUD chuyển chế độ bằng
  `GameHud.current_mode` (MATCH / SHOP).

---

## 6. Trạng thái phát triển

### Đã xong ✅

- [x] Data layer: 3 autoload DB (Ingredient/Recipe/Item) tự nạp `.tres`
- [x] Nội dung khởi điểm: 8 ingredient, 14 recipe, 18 item chính thức + 3 item test, 8 boss resource (7 boss trong pool)
- [x] `DeckManager` (xáo/rút), `HandManager` (chọn/extract, bố cục hình cung)
- [x] `ScoringSystem`: pipeline trigger, ghép món tự động, score×mult
- [x] `MatchManager`: vòng đời stage, thắng/thua, meta effect, trình diễn trigger
- [x] `StageManager`: tiến stage, roll boss (7 con, không lặp trong run), target theo bảng
- [x] `ShopManager`: kệ item, reroll, 3 gói, xóa lá; chặn mua khi đủ 5 item (D-04)
- [x] `AudioManager` (autoload scene): BGM + bộ SFX
- [x] UI: MainMenu, Match (HUD/tay bài/ActiveMenu/DeckViewer/ItemTray/ScoringStage),
  StageClear, GameOver, Shop (kệ + draft overlay + bán item) — chi tiết mục 5

### Đang làm 🚧

- [ ] Tái thiết kế bộ recipe + điểm ingredient theo hướng archetype (mục 9)
- [ ] Cân bằng lại target (nhóm 16–18, 19–27) và điểm/lượt so với target

### Chưa làm 📋

- [ ] Nút **Continue** / **Settings** của Main Menu: UI có sẵn, logic để sau
- [ ] Hệ thống save/load (`user://savegame.save` hiện chỉ dùng để hiện/ẩn nút Continue)
- [ ] Boss nội dung thêm: pool hiện có 7 boss → đủ 21 stage; resource có 8 boss nhưng `boss_beeftax` chưa được thêm vào pool
- [ ] Hệ số target từ stage 28 (TBD — D-05)
- [ ] Asset art thật (một số item/recipe vẫn dùng ảnh "Apple Green" giữ chỗ)
- [ ] Item rarity 2–4 (hiện chỉ `rice_accumlator` là rarity 2)

### Bug / nợ kỹ thuật 🐛

> Chỉ liệt kê, **chưa sửa** (theo D-08: lần này chỉ viết tài liệu).

1. `StageManager.get_current_target_score()`: `base_target_score` chỉ 9 phần tử →
   **lỗi out-of-bounds từ nội bộ index 9 (stage thứ 28 hiển thị ra người chơi)**.
   Xử lý: hệ số nhân (D-05, TBD).
2. `StageManager._roll_new_boss()`: `boss_pool` chỉ 7 con, sau khi roll hết thì
   mảng rỗng → các boss stage kế tiếp **không có boss** (không crash, nhưng vi phạm
   tinh thần D-03). Cần thêm nội dung hoặc fallback (vòng lại / random có trùng) — chưa chốt.
3. `ShopManager.buy_item()` **đã kiểm tra** `max_active_items` (D-04) — mục cũ ghi
   "không kiểm tra → mua vô hạn" là **đúng tại thời điểm viết**, hiện đã được sửa;
   UI Shop cũng chặn mua khi đủ 5 item.
4. `RiceAccumlator.gd`: đã có hàm `on_play` (đúng tên, không còn `_on_play`). Nhưng
   logic hiện tại: `on_play` đếm số lá Rice trong lượt và **push trigger rỗng**,
   `on_ingredient_scored` so `rice_count > 2` rồi reset — tức phần thưởng dựa trên
   số Rice của **lượt trước**, không khớp description "≥3 lá Rice trong lượt hiện tại".
   Cần chốt ý nghĩa đúng.
5. `IngredientDB.get_ingredient_by_id(id)` trả default `1` (int) thay vì `null`
   → nhánh "không tìm thấy" trong `create_ingredient_instance_by_id` không bao giờ
   chạy đúng, fallback trỏ tới `test.tres` không tồn tại.
6. `RecipeDB.get_random_recipes` chọn từ **toàn bộ** recipe (kể cả đã unlock) → gói
   Công thức có thể ra món đã unlock (→ +1 cấp, đúng luật) lẫn món chưa unlock.
   Đây là hành vi có chủ đích; `select_recipe_choice` truy cập
   `recipes[chosen_recipe.recipe_id]` trực tiếp — an toàn với pool hiện tại nhưng
   nên dùng `get()` khi nguồn dữ liệu thay đổi.
7. `DeckManager.discard_pile` khai báo, chỉ được `clear()` mỗi stage — lá bị bỏ
   **không bao giờ** được thêm vào pile (vô tình đúng luật D-02 vì stage sau xáo
   lại từ bộ bài gốc). Lưu ý boss `discard_random_cards`: lá bị boss loại vẫn
   nằm trong `full_deck` nên xuất hiện lại stage kế tiếp (đúng D-02).
8. `RecipeData.min_ingredient/max_ingredient`: khai báo, chưa dùng trong matching.
9. `ItemData.price` **đã được dùng**: Shop lấy giá từ `ItemData.price` (5 hoặc 10),
   bán item = `max(1, price/2)` — mục cũ "chưa ai đọc price" đã lỗi thời.
10. `meatt` / `beef_steak_master` cùng target Beef Steak (additive vs ×2) — cân nhắc
	hợp nhất hoặc phân biệt rõ (nên làm cùng đợt tái thiết kế recipe).
11. 3 item `goldtest*` là nội dung test, `test_BeefBonusItem.gd` không có `.tres`
	(không nằm trong pool shop) — xem mục 4.4.5; cân nhắc đóng riêng `goldtest*`
	khỏi kệ shop.
12. `control.gd` / `control.tscn` ở root: bản viết tay, không phải dòng chính.
13. `old_code/ScoringSystem_old.gd`: tham khảo thế hệ trước.
14. Đề xuất: `tools/dump_content.gd` sinh bảng mục 4.4 tự động để không lệch.

---

## 7. Đường cong độ khó

> Chi tiết số đầy đủ: `BALANCE.md` §1. Mục này ghi nguyên tắc + bảng nhóm.
> **Ghi chú chỉ số:** code dùng stage nội bộ **0-based** (`StageManager.current_stage`),
> trong khi UI (HUD, Stage Clear, Game Over) hiển thị **Stage = nội bộ + 1**.
> Bảng bên dùng số **Stage hiển thị** (1–27).

### 7.1. Công thức & bảng target (code hiện tại)

```
target = base_target_score[nội bộ/3] × base_mult[nội bộ%3]
base_target_score = [1, 300, 800, 2000, 5000, 11000, 20000, 35000, 50000]
base_mult         = [1.0, 1.5, 2.0]
```

Mỗi "nhóm" = 3 stage liên tiếp dùng cùng `base`; trong nhóm: stage đầu ×1.0,
giữa ×1.5, cuối (boss) ×2.0.

| Stage (hiển thị) | Nhóm (nội bộ index) | base | Target [đầu / giữa / boss] | Boss |
|---|---|---|---|---|
| 1–3 | 0 | 1 | 1 / 1.5 / 2 | ở 3 |
| 4–6 | 1 | 300 | 300 / 450 / 600 | ở 6 |
| 7–9 | 2 | 800 | 800 / 1200 / 1600 | ở 9 |
| 10–12 | 3 | 2000 | 2000 / 3000 / 4000 | ở 12 |
| 13–15 | 4 | 5000 | 5000 / 7500 / 10000 | ở 15 |
| 16–18 | 5 | 11000 | 11000 / 16500 / 22000 | ở 18 |
| 19–21 | 6 | 20000 | 20000 / 30000 / 40000 | ở 21 |
| 22–24 | 7 | 35000 | 35000 / 52500 / 70000 | ở 24 |
| 25–27 | 8 | 50000 | 50000 / 75000 / 100000 | ở 27 |
| 28+ | (vượt bảng) | TBD | TBD (hệ số nhân) | mỗi stage %3 |

> Nhóm 16–18 giờ dùng **base 11000** (code đã sửa, khác `1100` trong bản doc cũ)
> → đường cong hiện **đồng đều tăng**; mục 9 "nhóm 16–18 thấp hơn 13–15" đã hết.
> Out-of-bounds thực sự rơi ở **Stage hiển thị 28** (nội bộ index 9) — xem D-05.

**Nguồn tăng trưởng của người chơi:** item (kệ shop), nâng cấp công thức
(gói công thức), thêm nguyên liệu (gói nguyên liệu), xoá lá rác, lãi suất vàng,
bán item.

**Lưu ý cân bằng:** với ~4 Play/stage và điểm/lượt hiện tại (xem §4.5 của
`BALANCE.md`), các target từ nhóm 6 (20000) trở đi rất khó đạt nếu không có item
nhiều + nâng cấp món; cần hiệu chỉnh khi làm đợt tái thiết kế recipe.

---

## 8. Glossary

| Thuật ngữ | Nghĩa |
|---|---|
| Lá / Thẻ (card) | Một bản của Ingredient trong bộ bài (Instance) |
| Nguyên liệu (ingredient) | Loại lá (Beef, Rice, …) — `IngredientData` |
| Bộ bài (deck) | Toàn bộ lá sở hữu của người chơi — `GameManager.player_deck` |
| Tay bài (hand) | Lá đang trên tay (tối đa 7) |
| Nấu / Play | Chọn ≤5 lá đánh ra, hệ thống ghép món và cộng điểm |
| Món (recipe / dish) | Công thức nguyên liệu; "dish" = một lần món được nấu ra trong lượt |
| Pipeline | Danh sách trigger (góp điểm) của một dish |
| Trigger | Một kết quả góp điểm: `score`, `mult`, `x_mult`, meta effect |
| Item (Joker) | Thẻ trợ giúp; kích hoạt qua hook, tối đa 5 |
| Hook | Scoring: `on_play / on_ingredient_scored / on_recipe_scored`; lifecycle: `on_stage_start / after_match / on_discard` (xem 3.4) |
| Meta effect | Effect không phải điểm món: `add_money`, `add_plays`, `add_discards`, `max_interest_gold`, `set_max_draw`, `discard_random_cards`, `set_max_hand_size`, `downgrade_recipe` |
| Boss | Item đặc biệt (`is_boss`) chỉ kích hoạt tạm trong stage boss; không chiếm suất item |
| Stage / Màn | Một vòng "cooking" có mục tiêu điểm + 4 lượt Play cơ bản; giữa các stage là Shop; code index 0-based, UI hiển thị từ Stage 1 |
| Run | Cả trận chơi (vô hạn stage), bắt đầu bằng bộ bài 40 lá + 4 vàng |
| Gói (pack) | Cơ chế Shop 1-lần/stage: Công thức / Nguyên liệu / Xóa lá |
| Reroll | Xay lại 3 ô item ở kệ, giá tăng dần mỗi lần |

---

## 9. Câu hỏi đang treo

> Các câu hỏi dưới đây phản ánh code hiện tại và các quyết định thiết kế chưa chốt.

- [ ] **Hệ số target từ Stage hiển thị 28 trở đi** (D-05): chọn ×1.5 mỗi nhóm mới hay công thức khác?
- [ ] **Boss pool cạn**: hiện có 7 boss, sau 21 stage boss pool rỗng và stage boss tiếp theo không có boss. Chọn thêm boss, cho phép lặp, hay vòng lại pool?
- [ ] **Ba item `goldtest1/2/3`**: xoá, đóng riêng khỏi kệ shop, hay đổi thành item thật?
- [ ] **Rice Accumlator**: giữ logic cộng dồn số Rice qua lượt (code hiện tại) hay đổi thành thưởng khi có ≥3 Rice trong chính lượt hiện tại (description)?
- [ ] **Tái thiết kế recipe + điểm ingredient theo archetype**: bộ 14 recipe và 8 ingredient hiện tại là prototype tạm thời; cần chốt các hướng Meat / Spice / Garden / Pantry trước khi sửa `.tres`.
- [ ] **Giá item**: hiện Shop đọc `ItemData.price` (5 hoặc 10), nhưng có nên chuẩn hoá theo rarity không?
- [ ] **Continue / Settings**: các nút đã có giao diện nhưng logic save/load và settings để phát triển sau này.

> Các vấn đề đã giải quyết: stage dùng index 0-based đã được ghi rõ ở §7; nhóm 16–18
> trong code hiện là base 11000; hook `on_play` của Rice Accumlator đã có đúng tên;
> `ShopManager.buy_item()` đã chặn giới hạn 5 item; `ItemData.price` đã được Shop đọc.


---

## Ghi chú bổ sung

- `old_code/ScoringSystem_old.gd`: tham khảo cách thiết kế pipeline thế hệ trước
  (signal, breakdown) khi làm UI hiển thị chi tiết điểm.
- `control.gd`/`control.tscn` ở root: bản playground viết tay, không phải dòng chính
  (dòng chính: `MainMenu.tscn` → `MatchManager.tscn` ⇄ `ShopScence.tscn`).
- Luồng scene hiện tại: **MainMenu** (main scene) → Play → **MatchManager** →
  thắng stage → **ShopScence** → sang stage kế tiếp (về MatchManager) hoặc
  thua → **GameOverUI** (nút New Run / Main Menu).
