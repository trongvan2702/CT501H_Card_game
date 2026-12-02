# BALANCE.md — Số cân bằng

> Tài liệu phụ của `GDD.md`. Ở đây chỉ chứa **con số**; luật chơi giải thích ở GDD.
> Khi đổi số trong code (`StageManager`, `ItemDB`, `ShopManager`, các `.tres`),
> cập nhật lại file này.

Cập nhật gần nhất: 2026-12-02

---

## 1. Target score theo stage

**Công thức (code):** `StageManager.get_current_target_score()`

```
target = base_target_score[nội bộ/3] × base_mult[nội bộ%3]
        (nội bộ = StageManager.current_stage, 0-based; UI hiển thị Stage = nội bộ + 1)
base_target_score = [1, 300, 800, 2000, 5000, 11000, 20000, 35000, 50000]
base_mult = [1.0, 1.5, 2.0]
```

> Bản doc cũ ghi base nhóm 16–18 = 1100 → **đã sửa trong code thành 11000**
> (2026-12-02), đường cong hiện đồng đều tăng.

### 1.1. Bảng target đầy đủ (Stage = số hiển thị ra người chơi)

| Stage | Nhóm (nội bộ index) | Hệ số | Target |
|---|---|---|---|
| 1 | 0 | 1.0 | **1** |
| 2 | 0 | 1.5 | **1.5** |
| 3 | 0 | 2.0 | **2** (boss) |
| 4 | 1 | 1.0 | **300** |
| 5 | 1 | 1.5 | **450** |
| 6 | 1 | 2.0 | **600** (boss) |
| 7 | 2 | 1.0 | **800** |
| 8 | 2 | 1.5 | **1200** |
| 9 | 2 | 2.0 | **1600** (boss) |
| 10 | 3 | 1.0 | **2000** |
| 11 | 3 | 1.5 | **3000** |
| 12 | 3 | 2.0 | **4000** (boss) |
| 13 | 4 | 1.0 | **5000** |
| 14 | 4 | 1.5 | **7500** |
| 15 | 4 | 2.0 | **10000** (boss) |
| 16 | 5 | 1.0 | **11000** |
| 17 | 5 | 1.5 | **16500** |
| 18 | 5 | 2.0 | **22000** (boss) |
| 19 | 6 | 1.0 | **20000** ⚠️ |
| 20 | 6 | 1.5 | **30000** |
| 21 | 6 | 2.0 | **40000** (boss) |
| 22 | 7 | 1.0 | **35000** ⚠️ |
| 23 | 7 | 1.5 | **52500** |
| 24 | 7 | 2.0 | **70000** (boss) |
| 25 | 8 | 1.0 | **50000** ⚠️ |
| 26 | 8 | 1.5 | **75000** |
| 27 | 8 | 2.0 | **100000** (boss) |

⚠️ = target stage đầu nhóm **thấp hơn** boss của nhóm trước (19: 20000 < 18: 22000;
22: 35000 < 21: 40000; 25: 50000 < 24: 70000) — vẫn còn "méo" giữa các nhóm
(đã hết lỗi 16–18 = 1100). Xem §6.

### 1.2. Stage 28 trở đi

`base_target_score` chỉ có 9 phần tử → code sẽ lỗi out-of-bounds khi nội bộ index 9
(tức **Stage hiển thị 28**). Quyết định D-05: **nhân thêm hệ số** — giá trị hệ số
**TBD**.

| Dự kiến | Giá trị |
|---|---|
| Hệ số mỗi nhóm mới (stage 28, 31, 34…) | TBD — đề xuất ×1.5 |
| Công thức dự kiến | `target = base_target_score[giá trị nhóm đã mở rộng] × base_mult[...]` |

Cần chốt: bảng target có nên tiếp tục tăng tuyến tính, hay nhân dần theo nhóm?

### 1.3. Ước lượng điểm mỗi lượt chơi (để hiệu chỉnh)

Điểm 1 lượt = `(Σ score pipeline) × final_mult` (một `final_mult` chung, xem §4.1) —
không cộng dồn "giá trị món" riêng cho từng món như bảng 5.1.

Tay 5 lá, dùng món đã unlock sẵn, **không item**:

| Tình huống | Pipeline: Σ score / final_mult | Điểm |
|---|---|---|
| 5 lá → 1 món Super Disk (4 lá) + 1 lá rác | (55+80)=135 × 1.8 | 243 |
| 5 lá → 1 món Gourmet Meal (5 lá, mult 0) | (90+100)=190 × 1.0 | 190 |
| 4 lá → 2 món Salted Rice (rice+salt, rice+salt) | (40+40)=80 × (1+1+1)=3.0 | 240 |
| 3 lá → 1 món Grilled Chicken (chicken+salt) | (22+20+12)=54 × 1.5 | 81 |

→ Nếu không có item, điểm/lượt ≈ **80–243** tuỳ cách xếp món (nấu 2 món 2-lá
cùng lượt cho ~240, gần bằng 1 món 4-lá to). 4 lượt/stage: **~300–900 / stage**
(trước item). Từ stage 19 (20000) trở đi **không thể đạt được nếu không có
item/nâng cấp** — cần hiệu chỉnh (xem §6).

---

## 2. Bộ bài & tay bài

| Thông số | Giá trị | Nguồn |
|---|---|---|
| Bộ bài khởi đầu | 8 loại × 5 = 40 lá | `GameManager._build_starter_deck()` |
| Tay bài tối đa | 7 (6 khi boss The Crammer) | `MatchManager.max_hand_size` |
| Chọn tối đa mỗi lượt | 5 | `HandManager.max_select` |
| Lượt Play / stage | 4 (± item/boss) | `MatchManager.start_new_stage()` |
| Lượt Discard / stage | 3 (± item/boss) | `MatchManager.start_new_stage()` |
| Rút bù sau mỗi lượt | tối đa 8 lá (3 khi boss The Miser) | `GameManager.maximum_draw_card`, reset = 8 ở `start_new_stage()` |
| Lá bỏ | vào discard pile, **không dùng lại trong stage** | D-02 |

**Ghi chú thiết kế:** bộ bài 40 lá, tay 7, chọn 5 → xoay bộ bài 40 lá sau ~8 lượt.
Với 4 lượt/stage thì bộ bài hầu như không bao giờ cạn trong một stage → discard pile
chủ yếu có tác dụng "giảm số lá rác" chứ ít ảnh hưởng cân bằng.

---

## 3. Kinh tế

| Mục | Giá trị | Nguồn |
|---|---|---|
| Vàng khởi đầu | **4** (đang ở mức test, xem GDD §9) | `GameManager.start_new_run()` |
| Thưởng thắng stage (base) | 3–5 = `(index nhóm % 3) + 3` | `StageManager.get_stage_reward()` |
| Lãi suất | `vàng ÷ 5` (làm tròn xuống) | `MatchManager._win_stage()` |
| Trần lãi | 5 (đổi bằng effect `max_interest_gold`) | `MatchManager.max_interest_gold` |
| Bán item | `max(1, price / 2)` vàng | `ItemCard._calculate_sell_price()` |

### 3.1. Bảng giá Shop

| Dịch vụ | Giá | Số lần / stage | Ghi chú |
|---|---|---|---|
| Item (kệ 3 ô) | theo `ItemData.price` (5 hoặc 10) | không giới hạn số lần, nhưng tối đa **5 item trang bị** | D-04 |
| Reroll kệ item | 5, +1 mỗi lần reroll | không giới hạn | `ShopManager.reroll_cost` |
| Gói Công thức | 5 | 1 | chọn 1/3 → mở khóa hoặc +1 cấp |
| Gói Nguyên liệu | 5 | 1 | chọn 1/3 lá → thêm vào bộ bài |
| Xóa lá | 5 | 1 | bộ bài phải > 3 lá |

### 3.2. Rarity & trọng số rơi

| Rarity | Giá item hiện có | Trọng số | Xác suất (nếu chỉ có 1 rarity trong pool) |
|---|---|---|---|
| 1 — Common | 5 hoặc 10 | 80 | 80% |
| 2 — Uncommon | 5 (rice_accumlator) | 15 | 15% |
| 3 — Rare | (chưa có item) | 3 | 3% |
| 4 — Legendary | (chưa có item) | 2 | 2% |

Nguồn: `ItemDB._get_rarity_weight()`.
**Hiện chỉ có 1 item rarity 2** (`rice_accumlator`), 20 item thường còn lại rarity 1
(3 item `goldtest*` là nội dung test — GDD §4.4.5) → kệ shop gần như luôn ra item
rarity 1. Cần thêm item rarity 2–4 để cơ chế này có ý nghĩa.

---

## 4. Công thức

### 4.1. Điểm lượt Play (pipeline chung)

Một lượt Play tính **một lần duy nhất** trên toàn bộ pipeline, không nhân riêng từng món:

```
Điểm lượt = ( Σ score mọi trigger ) × final_mult
final_mult = 1.0
  trigger x_mult = false → final_mult += trigger.mult
  trigger x_mult = true  → final_mult *= trigger.mult
```

Trigger trong pipeline gồm: `on_play` (đầu pipeline) → mỗi nguyên liệu được dùng
(score của lá) + item `on_ingredient_scored` → mỗi món (recipe score/mult) +
item `on_recipe_scored`.

**Hệ quả quan trọng:** nấu **nhiều món trong 1 lượt** làm các `mult` additive
cộng dồn lên cùng một `final_mult` → 2 món cùng lúc giá trị **cao hơn** tổng
giá trị đơn lẻ của 2 món (xem §1.3).

### 4.2. Cấp công thức (upgrade)

```
score món = base_score + (cấp - 1) × bonus_score_per_level
mult món  = base_mult  + (cấp - 1) × bonus_mult_per_level
```

Giá trị `bonus_*` hiện tại: xem bảng GDD §4.4.2 / các file `resources/recipes/*.tres`.

**Tỉ lệ tăng theo cấp (mẫu):**

| Món | lv1 | lv2 | +1 cấp tăng |
|---|---|---|---|
| Super Disk | (55 + Σ nguyên liệu 80) × 1.8 = 243 | (55+30 + 80) × 2.0 = 330 | +87 (+36%) |
| Salted Rice | (16 + 24) × 2.0 = 80 | (31 + 24) × 2.1 = 115.5 | +35.5 (+44%) |
| Beef Steak | (25 + 38) × 1.5 = 94.5 | (40 + 38) × 1.6 = 124.8 | +30 (+32%) |

→ Nâng cấp món 2 lá tăng ~35–45% giá trị, món 4 lá tăng ~36%. **Không đồng đều theo
số nguyên liệu** — nếu muốn công bằng, chuẩn hoá `bonus_score_per_level` theo
số nguyên liệu (xem GDD §9 / câu hỏi về balance).

### 4.3. Giá trị nguyên liệu

| Ingredient (id) | base_score |
|---|---|
| Beef (beef) | 30 |
| Chicken (chicken) | 20 |
| Egg (egg) | 20 |
| Cabbage (cabbage) | 18 |
| Tomato (tomato) | 15 |
| Rice (rice) | 12 |
| Salt (salt) | 12 |
| Chili (chili) | 8 |

> Bản doc cũ dùng tên "Pepper" — ingredient thực tế trong `resources/ingredients/`
> là **chili.tres** (id `chili`). Các recipe/item cũng dùng id `chili`.

---

## 5. Bảng nội dung đầy đủ (tham chiếu nhanh)

### 5.1. Recipe (14 — bộ prototype hiện tại)

> Bộ recipe này là **tạm thời**, sẽ thay thế bằng bộ theo archetype (GDD §9).
> "Giá trị lv1" = `(base_score + Σ base_score nguyên liệu) × (1 + base_mult)`
> (ingredient: beef 30, chicken 20, egg 20, cabbage 18, tomato 15, rice 12,
> salt 12, chili 8 — xem §4.3).

| id | Nguyên liệu | base_score | base_mult | bonus_score | bonus_mult | Giá trị lv1 | Unlock |
|---|---|---:|---:|---:|---:|---:|---|
| beef_steak | beef+chili | 25 | 0.5 | 15 | 0.1 | 94.5 | ✅ |
| beef_stew | beef+tomato+salt | 40 | 0.7 | 20 | 0.1 | 164.9 | 🔒 |
| chicken_fried_rice | chicken+chili+salt | 35 | 0.6 | 20 | 0.2 | 120 | 🔒 |
| chili_chicken | chicken+chili | 30 | 0.8 | 15 | 0.1 | 104.4 | 🔒 |
| chili_salt | salt+chili | 20 | 1.0 | 15 | 0.1 | 80 | ✅ |
| fresh_salad | tomato+cabbage | 20 | 0.4 | 15 | 0.1 | 74.2 | ✅ |
| garden_salad | tomato+chicken+salt+cabbage | 55 | 0.8 | 25 | 0.3 | 216 | 🔒 |
| gourmet_meal | beef+cabbage+chicken+rice+egg | 90 | 0.0 | 50 | 0.5 | 190 | ✅ |
| grilled_chicken | chicken+salt | 22 | 0.5 | 15 | 0.1 | 81 | ✅ |
| kimchi | cabbage+chili | 20 | 0.4 | 15 | 0.1 | 64.4 | ✅ |
| meat_meat | beef+chicken | 75 | 0.5 | 10 | 0.1 | 187.5 | 🔒 |
| omelette | egg+egg | 25 | 0.5 | 15 | 0.1 | 97.5 | ✅ |
| salted_rice | rice+salt | 16 | 1.0 | 15 | 0.1 | 80 | ✅ |
| super_disk | beef+chicken+cabbage+rice | 55 | 0.8 | 30 | 0.2 | 243 | ✅ |

### 5.2. Item (21 thường + 7 boss)

Chi tiết (giá, rarity, hook, hiệu ứng) xem `GDD.md` §4.4.3–4.4.4. Con số cần chú ý
đặt cân bằng:

- Giá item: 5 hoặc 10 (theo `ItemData.price`); bán = `max(1, price/2)`.
- Rarity: 20 item thường = rarity 1, `rice_accumlator` = rarity 2 (GDD §3.6 / §3.2).
- Boss: 7 con (GDD §4.4.4), không giá mua, không chiếm suất item.

---

## 6. Số cần hiệu chỉnh (theo thứ tự ưu tiên)

1. **Target Stage 1–3 = 1–2 điểm** → hiện là giá trị test/dạy cơ bản, cần chốt lại.
2. **Target giữa các nhóm vẫn có đoạn giảm**: Stage 19 (20000) < Stage 18 (22000),
   Stage 22 (35000) < Stage 21 (40000), Stage 25 (50000) < Stage 24 (70000).
3. **Target Stage 19+** không đạt được với 4 lượt × khoảng 250 điểm → cần item/nâng
   cấp, nhưng kinh tế hiện tại (4 vàng đầu, thưởng 3–5) tăng trưởng rất chậm.
4. **Hệ số Stage 28+** — TBD (D-05); hiện code out-of-bounds ở Stage hiển thị 28.
5. **Giá trị món lệch mạnh** (64.4–243; Gourmet Meal 190) → recipe 2-lá có Mult
   cao và khả năng nấu lặp có thể cạnh tranh recipe lớn; cần thiết kế lại theo archetype.
6. **Nâng cấp recipe không đồng đều** theo số nguyên liệu (+32% Beef Steak vs +44%
   Salted Rice trong mẫu cũ); cần chuẩn hoá sau khi chốt bộ recipe mới.
7. **Rarity**: chỉ có 1 item rarity 2, chưa có rarity 3–4; shop chưa tạo nhiều
   quyết định theo độ hiếm.
8. **Đầu vào economy**: item giá 5/10 nhưng vàng đầu chỉ 4 → người chơi không
   mua được item ở shop đầu tiên nếu không thắng stage; cần xác nhận đây là chủ ý.

> Nhóm 16–18 = **11000** đã được sửa, không còn là lỗi 1100. `ItemData.price` và
> giới hạn 5 item đã được code sử dụng; các ghi chú cũ nói ngược lại đã xoá.
