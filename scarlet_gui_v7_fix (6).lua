--[[
  Scarlet GUI  V7.2.0  -  Roblox (Luau)
  Dùng như LocalScript (StarterPlayerScripts / StarterGui) hoặc chạy bằng executor.
  - Bấm logo (hoặc RightShift) để mở/đóng, kéo logo / thanh tiêu đề để di chuyển.
  - Viết logic cho skill tại hàm onSkillToggle bên dưới.
  - Logo: dán asset id vào LOGO_IMAGE (Roblox không đọc được ảnh base64).
  - Tự động lưu chỉ hoạt động khi môi trường có writefile/readfile (executor).
  - Mỗi skill có ô script Lua riêng (Setting > Chỉnh sửa > Script). Bật skill = chạy script, tắt = dừng.
  - Script cần loadstring (executor) hoặc SCRIPT_COMPILER (Fiu/Rerubi) khi chạy trong game thật.
  - V6.5: nhấn giữ rồi kéo để đổi vị trí ô/skill; trong Chỉnh sửa kéo ra ngoài GUI để tách thành cửa sổ riêng.
  - V6.5: Setting có thêm Hình ảnh (nền/logo bằng ID), Nhạc, Ngôn ngữ (VI/EN), Off all.
  - V6.7: Ô đầu tiên là Info (giới thiệu, tác giả, thời gian server, FPS, ms, server nước nào).
          Chỉnh sửa chuyển thành biểu tượng cây bút ở thanh tiêu đề, cạnh tên tác giả.
  - V6.9: cây bút vẽ lại dạng viền; tìm kiếm lọc cả skill; bỏ chấm hồng khi nhấn giữ; quả cầu kéo xoay nhanh, rõ hơn.
  - V7.0: sửa ID nhạc (báo lỗi rõ ràng, hỗ trợ link .mp3); chế độ thư mục; script tối đa 30000 ký tự;
          sóng nước khi nhấn; giữ logo 1,5 giây (không kéo) để hiện menu chế độ hình tròn.
  - Server nước nào: Roblox không cho client đọc vị trí server. Muốn hiện, đặt ServerCountry.server.lua
    vào ServerScriptService (cần bật Allow HTTP Requests) hoặc điền SERVER_COUNTRY bên dưới.

  V7.1 (mới):
  - Kéo góc dưới bên phải để đổi kích thước GUI (Setting > Chung). Chạm 2 lần vào góc để về tự động.
  - Trình soạn thảo: phông Monospace, cỡ chữ, đánh số dòng (tính cả dòng tự xuống hàng), Tab thông minh, tự thụt dòng.
  - Huy hiệu trạng thái (đang chạy + thời gian / đã dừng / lỗi / chưa lưu / kết quả Sherlock).
  - Nút Sherlock (Edit): bảng bên cạnh dò lỗi cú pháp, biến chưa khai báo, vòng lặp treo, service bị chặn, dấu hiệu nguy hiểm,
    kể cả script ngoài (loadstring(game:HttpGet(...))): chỉ tải về để phân tích, KHÔNG chạy.

  V7.2 (mới):
  - Menu giữ logo: zoom góc 3 xa gấp đôi (tối đa 1200 studs); chạm logo khi đang zoom (góc 1 hoặc 3) để tắt zoom.
  - Menu giữ logo: nút Change interface (Beta) đổi sang giao diện mới (Aurora); bấm lại để về giao diện cũ.
    Giao diện cũ được giữ nguyên (mọi Style / Sáng-Tối / Màu cũ vẫn còn), chỉ là bật/tắt giao diện mới.
]]

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local GuiService = game:GetService("GuiService")

------------------------------------------------------------------ CẤU HÌNH
local LOGO_IMAGE = ""                       -- vd: "rbxassetid://123456789"
local SAVE_FILE = "scarlet_gui_v1.json"
local TOGGLE_KEY = Enum.KeyCode.RightShift
local MAX_CODE = 30000                      -- số byte tối đa cho script của mỗi skill
local AUTHOR = "Scarlet Romen"
local VERSION = "V7.2.0"
local SERVER_COUNTRY = ""                   -- tuỳ chọn: tự điền tên nước của server, vd "Singapore (SG)"
-- Trình biên dịch Lua. nil = dùng loadstring (executor / LoadStringEnabled).
-- Trong game thật, thay bằng hàm của Fiu/Rerubi: function(code, chunk, env) ... return fn end
local SCRIPT_COMPILER = nil
-- Nơi đặt GUI: "auto" (gethui > CoreGui > PlayerGui), hoặc ép "playergui" / "coregui" / "gethui".
-- Nếu GUI không hiện ra: thử đổi sang "playergui" (một số executor sau khi cập nhật làm gethui/CoreGui không hiển thị).
local GUI_PARENT = "auto"
-- Chỉnh vị trí sóng nước nếu bị lệch (đơn vị pixel): DX dương = dịch sang phải, DY dương = dịch xuống.
local RIPPLE_DX, RIPPLE_DY = 0, 0
local FONT, FONT_B = Enum.Font.SourceSans, Enum.Font.SourceSansSemibold

-- Được gọi mỗi khi bật/tắt một skill
local function onSkillToggle(itemName, skillName, on)
	-- TODO: viết logic skill ở đây
	-- print(itemName, skillName, on)
end

------------------------------------------------------------------ DỮ LIỆU
local DEF = { autosave = false, go = 1, lo = 0.8, ls = 1, gs = 1, theme = "light", style = "basic", scheme = "", loop = "",
	lang = "vi", bgid = "", bgo = 0.6, logoid = LOGO_IMAGE, music = "", mvol = 0.6, mspd = 1, mloop = true, foldermode = false, rippleY = 0,
	mono = true, monofont = "Code", csize = 15, lnum = true, smarttab = true, autoind = true, tabw = 4, resize = true, gw = 0, gh = 0, ui2 = false }

local function copy(t)
	local r = {}
	for k, v in pairs(t) do r[k] = v end
	return r
end

local function fresh()
	local list = {}
	for i = 1, 10 do
		local sk = {}
		for j = 1, 5 do sk[j] = { name = "Skill " .. j, on = false, code = "" } end
		list[i] = { name = tostring(i), skills = sk }
	end
	return list
end

local items = fresh()
local set = copy(DEF)
local folders = {}   -- thư mục: { id, name, open }. Ô nào có it.folder = id thì nằm trong thư mục đó
local RAD = {}       -- trạng thái menu giữ logo / sóng nước
RAD.X = { t0 = setmetatable({}, { __mode = "k" }) }   -- V7.1: Sherlock / trình soạn thảo (gắn vào đây để không thêm biến local)
local MUS = { err = nil, busy = false, token = 0 }   -- trạng thái tải nhạc
local lpos, gpos = nil, nil
local logoHome = true   -- true = logo ở vị trí mặc định (giữa trên cùng), tự canh lại khi đổi kích thước
-- cur: -1 = ô "Info", 0 = Chỉnh sửa (nút cây bút), 1..#items = các ô, #items+1 = Setting
local cur = -1
local esub, eitem, sub = "items", 1, "gen"
local escr = 1   -- skill đang chọn trong tab Script
local open = false
local guiHome = true      -- true = GUI ở giữa màn hình, tự canh lại khi đổi kích thước
local suppressUntil = 0   -- chặn click ngay sau khi kéo thả
local offMsg = nil        -- thông báo của tab Off all

------------------------------------------------------------------ NGÔN NGỮ / LANGUAGE
local LANG = {
	vi = {
		info = "Info", info_intro = "Scarlet GUI là bảng điều khiển gọn nhẹ: bật/tắt skill, viết script Lua riêng cho từng skill, đổi giao diện, màu, nhạc và ảnh nền.",
		info_author = "Tác giả", info_srv_time = "Server đã chạy", info_my_time = "Bạn ở trong server", info_fps = "FPS", info_ping = "Ping",
		info_country = "Server ở nước", info_unknown = "Không xác định", info_detecting = "Đang dò…",
		edit = "Chỉnh sửa", setting = "Setting", edit_mode = "Chế độ chỉnh sửa", item_n = "Mục %d",
		sub_items = "Mục", sub_skills = "Skill", sub_script = "Script",
		add_item = "+ Thêm ô", add_skill = "+ Thêm skill", add_vault = "+ Thêm kho code", ph_vault = "Tên kho %d", copied = "Đã copy ✓", copy = "Copy code", copy_fail = "Executor không hỗ trợ copy", vault_ph = "-- Dán code cần lưu ở đây", ph_item = "Tên ô %d", ph_skill = "Tên skill %d",
		del_confirm = "Xoá?", no_skill_item = "Ô này chưa có skill.",
		no_skill_view = "Chưa có skill nào. Vào Chỉnh sửa > Skill để thêm.", unnamed = "(chưa đặt tên)", no_result = "Không tìm thấy skill nào.",
		lua_ph = "-- Viết Lua ở đây", chars = "%d/%d ký tự", chars_typed = "Đã nhận %d/%d ký tự · bấm Lưu để kiểm tra",
		err = "Lỗi: %s", save = "Lưu", save_hint = "Lưu script", run = "Chạy thử", run_hint = "Lưu và bật skill",
		stop = "Dừng", stop_hint = "Tắt skill", saved_rerun = "Đã lưu · đã chạy lại ✓",
		saved_bad = "Đã lưu script nhưng chưa chạy được: %s", saved_ok = "Đã lưu, cú pháp OK ✓",
		saved_session = "Đã lưu, cú pháp OK ✓ (chỉ trong phiên này, bật Tự động lưu để ghi file)",
		running_ok = "Đang chạy ✓", stopped = "Đã dừng",
		help = "Có sẵn: connect(sig, fn), setProp(obj, tên, giá trị), onStop(fn), task.*, player. Instance.new, connect và setProp tự dọn khi tắt skill.",
		drag_hint = "Giữ ≡ rồi kéo để đổi vị trí · kéo ra ngoài GUI để tách thành cửa sổ riêng · bấm ← để đưa vào lại.",
		tab_gen = "Chung", search = "Tìm tab...", tab_ui = "Sáng/Tối", tab_style = "Giao diện", tab_color = "Màu", tab_loop = "Loop", tab_img = "Hình ảnh",
		tab_music = "Nhạc", tab_lang = "Ngôn ngữ", tab_off = "Off all",
		foldermode = "Chế độ thư mục", add_folder = "+ Thêm thư mục", ph_folder = "Tên thư mục %d", folder_n = "Thư mục %d",
		folder_hint = "Bấm nút vuông bên phải tên ô để cho ô vào thư mục (bấm tiếp để đổi thư mục hoặc ra ngoài). Bấm mũi tên đầu hàng thư mục để thu/mở.",
		rd_center = "Giữa", rd_far = "Xa · góc 3", rd_near = "Gần · góc 1", rd_black = "Đen", rd_kill = "Destroy", rd_sure = "Chắc chưa?", rd_confirm = "Phá huỷ Scarlet GUI? Mọi script đang chạy sẽ bị tắt.", rd_yes = "Có", rd_no = "Không",
		black_hint = "Chạm 2 lần để tắt",
		grp_editor = "Trình soạn thảo", grp_window = "Cửa sổ",
		mono = "Phông Monospace", sl_csize = "Cỡ chữ code", lnum = "Đánh số dòng", smarttab = "Tab thông minh",
		autoind = "Tự thụt dòng khi xuống dòng", tabw = "Độ rộng Tab", tabw_n = "%d khoảng trắng",
		smart_hint = "Tab chèn khoảng trắng tới mốc kế tiếp, Shift+Tab thụt ra. Enter giữ thụt dòng, thêm 1 cấp sau then/do/else/function và tự căn lại dòng end/else/until.",
		resize = "Kéo đổi kích thước", resize_hint = "Kéo góc dưới bên phải của GUI. Chạm 2 lần vào góc để về tự động.",
		resize_reset = "Đặt lại kích thước", resize_auto = "Tự động",
		pos_line = "Dòng %d, Cột %d · %d dòng", pos_total = "%d dòng",
		bd_run = "ĐANG CHẠY %s", bd_stop = "ĐÃ DỪNG", bd_err = "LỖI", bd_vault = "KHO CODE", bd_dirty = "CHƯA LƯU",
		bd_sher = "Sherlock: %s", bd_clean = "sạch", bd_counts = "%d lỗi · %d cảnh báo", bd_stale = " (cũ)",
		sher = "Sherlock", sher_sub = "dò lỗi script",
		sh_scan_one = "Quét skill này", sh_scan_all = "Quét tất cả", sh_ext = "Dò cả script ngoài",
		sh_ext_hint = "Tải nội dung link (loadstring/HttpGet) để phân tích. Chỉ đọc, không chạy chúng.",
		sh_copy = "Copy báo cáo", sh_clear = "Xoá kết quả", sh_idle = "Chưa quét. Bấm một nút quét bên dưới.", sh_scanning = "Đang quét…",
		sh_done = "Quét %d script (+%d ngoài): %d lỗi · %d cảnh báo · %d gợi ý", sh_clean = "Không thấy vấn đề nào ✓",
		sh_none_target = "Không có script nào để quét (kho code bị bỏ qua).", sh_tap_jump = "Bấm vào mục có số dòng để nhảy tới dòng đó trong trình soạn thảo.",
		sh_meta = "%d dòng · %s · mã %s", sh_ext_title = "↳ Script ngoài: %s",
		sh_sev_err = "LỖI", sh_sev_warn = "CẢNH BÁO", sh_sev_info = "GỢI Ý", sh_line = "dòng %d",
		sh_e_comment = "Chú thích dài chưa được đóng", sh_e_string = "Chuỗi chưa đóng (thiếu dấu nháy)", sh_e_long = "Chuỗi dài [[ ]] chưa được đóng",
		sh_s_extra_end = "Thừa end", sh_s_extra_until = "Thừa until", sh_s_end_repeat = "end đang đóng repeat (mở ở dòng %d), phải dùng until",
		sh_s_until = "until không khớp với %s (mở ở dòng %d)", sh_s_br_extra = "Thừa ngoặc %s", sh_s_br_mismatch = "Ngoặc %s không khớp với %s (mở ở dòng %d)",
		sh_s_missing_end = "Thiếu end/until cho %s mở ở dòng này", sh_s_br_open = "Ngoặc %s mở ở đây nhưng chưa được đóng",
		sh_nocompiler = "Không có loadstring nên chỉ kiểm tra được cấu trúc khối, chưa kiểm tra cú pháp đầy đủ.", sh_syntax = "Cú pháp: %s",
		sh_undef = "%s chưa được khai báo, trong sandbox sẽ là nil (dùng %d lần)", sh_undef_svc = "%s chưa khai báo. Thêm: local %s = game:GetService(\"%s\")",
		sh_undef_exec = "%s là API riêng của executor, sandbox Scarlet không có (sẽ là nil)", sh_glob = "Biến toàn cục %s được gán mà không khai báo local",
		sh_blocked = "Service %s bị sandbox chặn, script sẽ báo lỗi khi chạy", sh_wait = "%s() là hàm cũ, nên dùng task.%s()",
		sh_inf = "Vòng lặp vô hạn không có wait/yield/break, sẽ làm treo game", sh_net = "Gọi mạng tới: %s",
		sh_net_dyn = "Tải code bằng URL động (biến), không dò trước được", sh_dynload = "loadstring nhận chuỗi động, không biết trước code chạy gì",
		sh_webhook = "Có URL webhook Discord, dữ liệu có thể bị gửi ra ngoài", sh_cookie = "Có chuỗi liên quan cookie đăng nhập Roblox, rất nguy hiểm",
		sh_obf = "Có dấu hiệu che giấu mã (%s)", sh_obf_esc = "rất nhiều chuỗi escape", sh_obf_b64 = "chuỗi base64 rất dài", sh_obf_char = "nhiều string.char",
		sh_pin = "Link trỏ vào nhánh %s, nội dung có thể đổi bất cứ lúc nào. Nên ghim theo mã commit",
		sh_short = "Link rút gọn (%s), không biết đích thật", sh_private = "Bỏ qua địa chỉ nội bộ: %s",
		sh_fetch_fail = "Không tải được từ %s (executor không hỗ trợ HttpGet/request hoặc link lỗi)", sh_too_big = "Script ngoài quá lớn (%s), bỏ qua",
		sh_changed = "Nội dung link đã đổi so với lần quét trước (%s → %s)", sh_ext_limit = "Đã đạt giới hạn %d script ngoài mỗi lần quét",
		sh_depth = "Bỏ qua script ngoài lồng quá sâu: %s", sh_runtime = "Lỗi lúc chạy gần nhất: %s",
		sh_ext_ok = "Đã tải script ngoài từ %s (%s), xem kết quả bên dưới", sh_empty = "Script trống",
		gh_sherlock = "10. Trình soạn thảo & Sherlock",
		rd_ui = "Change interface (Beta)",
		ui2_note = "Đang dùng giao diện mới (Beta). Các mục Giao diện, Sáng/Tối và Màu sẽ áp dụng khi bạn quay về giao diện cũ (giữ logo > Change interface).",
		gh_ui2 = "11. Giao diện mới (Beta)",
		gb_ui2 = "Giữ logo 1,5 giây > bấm Change interface (Beta) để đổi sang giao diện mới. Bấm lại đúng nút đó để quay về giao diện cũ. Giao diện cũ và mọi cài đặt của nó vẫn được giữ nguyên. Chạm logo khi đang zoom góc 3 hoặc góc 1 để tắt zoom (góc 3 giờ xa gấp đôi).",
		gb_sherlock = "Edit > chip Sherlock mở bảng dò lỗi bên cạnh GUI. Quét skill này / Quét tất cả sẽ kiểm tra cú pháp, biến chưa khai báo, vòng lặp treo, service bị chặn, dấu hiệu nguy hiểm (webhook, cookie, mã che giấu). Bật Dò cả script ngoài để tải và phân tích cả script gọi qua loadstring(game:HttpGet(...)) mà không chạy chúng. Bấm vào mục có số dòng để nhảy tới dòng đó. Setting > Chung có Phông Monospace, Đánh số dòng, Tab thông minh, Tự thụt dòng, Kéo đổi kích thước.",
		st_loading = "Đang tải…", merr_type = "ID này không phải âm thanh (loại: %s).",
		merr_load = "Không tải được nhạc: ID bị riêng tư / bị Roblox chặn hoặc không tồn tại. Hãy dùng ID nhạc công khai, nhạc do chính bạn tải lên, hoặc dán link .mp3 (cần executor).",
		merr_url = "Executor không hỗ trợ tải link (cần writefile + getcustomasset).", merr_dl = "Không tải được link này.",
		theme_light = "Sáng (Light)", theme_dark = "Tối (Dark)", scheme_default = "Mặc định (theo Sáng/Tối)",
		st_basic = "Basic", st_hacker = "Hacker", st_professional = "Professional", st_newbie = "Newbie", st_coder = "Coder", st_studio = "Scarlet Studio", st_instant = "Instant script",
		sc_bw = "Trắng đen", sc_wr = "Trắng đỏ", sc_rb = "Đỏ đen", sc_wb = "Đen trắng", loop_off = "Tắt",
		autosave = "Tự động lưu", reset = "Reset", reset_hint = "Đặt lại mặc định", setting_reset = "Setting · đã reset",
		sl_go = "Độ mờ GUI", sl_lo = "Độ mờ logo", sl_ls = "Độ to logo", sl_gs = "Độ to GUI", sl_bgo = "Độ hiện ảnh nền", sl_ry = "Độ cao sóng nước (lên/xuống)",
		img_bg = "Ảnh nền (ID ảnh)", img_logo = "Ảnh logo (ID ảnh)", ph_img = "ID ảnh, vd 123456789",
		apply = "Áp dụng", img_note = "Dùng ID của Image (không phải Decal). Để trống = mặc định.",
		music_id = "Nhạc (ID âm thanh)", ph_music = "ID nhạc hoặc link .mp3", play_pause = "Phát / Tạm dừng",
		seek_back = "Tua -10s", seek_fwd = "Tua +10s", sl_vol = "Âm lượng", sl_spd = "Tốc độ nhạc", loop_music = "Lặp lại",
		st_playing = "Đang phát", st_paused = "Tạm dừng", st_stopped = "Đã dừng", st_none = "Chưa có nhạc",
		offall_btn = "Tắt tất cả script", offall_hint = "Off all", offall_running = "Đang chạy: %d script",
		offall_done = "Đã tắt %d script ✓", win_empty = "Trống",
		blocked = "Không được dùng %s", loadstring_str = "loadstring cần một chuỗi",
		no_loadstring = "Không có loadstring. Dùng executor hoặc đặt SCRIPT_COMPILER (Fiu/Rerubi).",
		no_setfenv = "Không thể cô lập môi trường (setfenv), đã chặn chạy.",
		sub_guide = "Hướng dẫn",
		gh_open = "1. Mở / đóng GUI",
		gb_open = "Bấm vào logo tròn (hoặc phím RightShift) để mở/đóng. Kéo logo hoặc thanh tiêu đề trên cùng để di chuyển. Giữ logo 1,5 giây (không kéo) để hiện menu các chế độ hình tròn.",
		gh_skill = "2. Bật / tắt skill",
		gb_skill = "Chọn một ô ở cột trái, rồi bấm công tắc của skill để bật/tắt. Chấm nhỏ bên phải tên ô nghĩa là ô đó đang có skill chạy. Nếu skill báo lỗi, dòng lỗi hiện ngay dưới công tắc.",
		gh_edit = "3. Thêm, đổi tên, xoá",
		gb_edit = "Bấm biểu tượng cây bút trên thanh tiêu đề (cạnh tên tác giả) để vào Chỉnh sửa. Vào Chỉnh sửa > Mục để thêm / đổi tên / xoá ô. Vào Chỉnh sửa > Skill để làm tương tự với skill (chọn ô ở thanh phía trên). Bấm × hai lần để xoá. Tên tối đa 24 ký tự.",
		gh_script = "4. Viết script cho skill",
		gh_vault = "Kho code (copy)",
		gb_vault = "Chỉnh sửa > Skill: bấm \"+ Thêm kho code\" để tạo mục chứa code. Mục này không có công tắc bật/tắt, chỉ có biểu tượng copy: bấm vào hàng để chép code vào clipboard. Dán code ở Chỉnh sửa > Script.",
		gb_script = "Chỉnh sửa > Script: chọn ô và skill, dán code Lua vào khung rồi bấm Lưu (kiểm tra cú pháp), Chạy thử (lưu và bật) hoặc Dừng.\nBật skill = chạy script, tắt skill = dừng và tự dọn.\nCó sẵn: connect(sig, fn), setProp(obj, tên, giá trị), onStop(fn), task.*, player. Instance.new, connect và setProp tự dọn khi tắt skill.\nTối đa 30000 ký tự mỗi skill. Cần executor có loadstring.",
		gh_move = "5. Đổi vị trí",
		gb_move = "Nhấn giữ khoảng 0.35 giây lên một ô (cột trái) hoặc một skill rồi kéo tới vị trí mới, vạch sáng cho biết chỗ sẽ thả. Trong Chỉnh sửa thì giữ nút ≡ rồi kéo.",
		gh_float = "6. Tách thành cửa sổ riêng",
		gb_float = "Trong Chỉnh sửa > Mục (hoặc Skill), giữ nút ≡ rồi kéo ra ngoài GUI. Ô/skill sẽ thành cửa sổ nhỏ có công tắc và vẫn hiện khi đóng GUI chính.\nĐưa vào lại: bấm ← trên cửa sổ, hoặc kéo cửa sổ thả lên GUI chính đang mở, hoặc bấm ← cạnh tên trong Chỉnh sửa.",
		gh_setting = "7. Setting",
		gb_setting = "Chung: tự động lưu, reset, độ mờ và độ to của GUI/logo.\nGiao diện: sáng/tối. Màu và Loop: màu chủ đạo và hiệu ứng đổi màu.\nHình ảnh: ảnh nền và ảnh logo bằng ID. Nhạc: phát nhạc bằng ID, tua, âm lượng, tốc độ.\nNgôn ngữ: Tiếng Việt / English. Off all: tắt tất cả script đang chạy.",
		gh_save = "8. Lưu dữ liệu",
		gb_save = "Bật Setting > Chung > Tự động lưu để giữ lại ô, skill, script và cài đặt cho lần sau (chỉ hoạt động trên executor có writefile/readfile). Nếu không bật, mọi thay đổi sẽ mất khi chạy lại script.",
		gh_note = "9. Lưu ý",
		gb_note = "Chỉ chạy script bạn tin tưởng. Sandbox của GUI chỉ là lớp bảo vệ nhẹ, có chặn một số service như HttpService, DataStoreService, CoreGui. Nếu có gì lạ, bấm Off all hoặc chạy lại script để tải lại GUI.",
	},
	en = {
		info = "Info", info_intro = "Scarlet GUI is a lightweight control panel: toggle skills, write a Lua script for each skill, and change theme, colors, music and background image.",
		info_author = "Author", info_srv_time = "Server uptime", info_my_time = "Time in server", info_fps = "FPS", info_ping = "Ping",
		info_country = "Server country", info_unknown = "Unknown", info_detecting = "Detecting…",
		edit = "Edit", setting = "Settings", edit_mode = "Edit mode", item_n = "Item %d",
		sub_items = "Items", sub_skills = "Skills", sub_script = "Script",
		add_item = "+ Add item", add_skill = "+ Add skill", add_vault = "+ Add code box", ph_vault = "Box name %d", copied = "Copied ✓", copy = "Copy code", copy_fail = "Executor has no clipboard", vault_ph = "-- Paste the code to store here", ph_item = "Item name %d", ph_skill = "Skill name %d",
		del_confirm = "Delete?", no_skill_item = "This item has no skills.",
		no_skill_view = "No skills yet. Go to Edit > Skills to add some.", unnamed = "(unnamed)", no_result = "No skills found.",
		lua_ph = "-- Write Lua here", chars = "%d/%d chars", chars_typed = "Received %d/%d chars · press Save to check",
		err = "Error: %s", save = "Save", save_hint = "Save script", run = "Run", run_hint = "Save and enable skill",
		stop = "Stop", stop_hint = "Disable skill", saved_rerun = "Saved · restarted ✓",
		saved_bad = "Script saved but cannot run: %s", saved_ok = "Saved, syntax OK ✓",
		saved_session = "Saved, syntax OK ✓ (this session only, enable Auto save to write a file)",
		running_ok = "Running ✓", stopped = "Stopped",
		help = "Available: connect(sig, fn), setProp(obj, name, value), onStop(fn), task.*, player. Instance.new, connect and setProp are cleaned up automatically when the skill is turned off.",
		drag_hint = "Hold ≡ and drag to reorder · drag outside the GUI to pop it out as its own window · tap ← to put it back.",
		tab_gen = "General", search = "Search tabs...", tab_ui = "Light/Dark", tab_style = "Interface", tab_color = "Color", tab_loop = "Loop", tab_img = "Images",
		tab_music = "Music", tab_lang = "Language", tab_off = "Off all",
		foldermode = "Folder mode", add_folder = "+ Add folder", ph_folder = "Folder name %d", folder_n = "Folder %d",
		folder_hint = "Tap the square button right of an item's name to put it in a folder (tap again to change folder or take it out). Tap the arrow at the start of a folder row to collapse/expand.",
		rd_center = "Center", rd_far = "Far · 3rd", rd_near = "Near · 1st", rd_black = "Black", rd_kill = "Destroy", rd_sure = "Sure?", rd_confirm = "Destroy Scarlet GUI? All running scripts will be turned off.", rd_yes = "Yes", rd_no = "No",
		black_hint = "Double-tap to turn off",
		grp_editor = "Code editor", grp_window = "Window",
		mono = "Monospace font", sl_csize = "Code font size", lnum = "Line numbers", smarttab = "Smart Tab",
		autoind = "Auto indent on new line", tabw = "Tab width", tabw_n = "%d spaces",
		smart_hint = "Tab inserts spaces up to the next stop, Shift+Tab outdents. Enter keeps the indent, adds a level after then/do/else/function and re-aligns end/else/until lines.",
		resize = "Drag to resize", resize_hint = "Drag the bottom-right corner of the GUI. Double-tap the corner to go back to automatic.",
		resize_reset = "Reset size", resize_auto = "Automatic",
		pos_line = "Ln %d, Col %d · %d lines", pos_total = "%d lines",
		bd_run = "RUNNING %s", bd_stop = "STOPPED", bd_err = "ERROR", bd_vault = "CODE VAULT", bd_dirty = "UNSAVED",
		bd_sher = "Sherlock: %s", bd_clean = "clean", bd_counts = "%d err · %d warn", bd_stale = " (old)",
		sher = "Sherlock", sher_sub = "script checker",
		sh_scan_one = "Scan this skill", sh_scan_all = "Scan all", sh_ext = "Scan external scripts too",
		sh_ext_hint = "Downloads link contents (loadstring/HttpGet) to analyze them. Read only, never executed.",
		sh_copy = "Copy report", sh_clear = "Clear results", sh_idle = "Not scanned yet. Tap a scan button below.", sh_scanning = "Scanning…",
		sh_done = "Scanned %d script(s) (+%d external): %d errors · %d warnings · %d tips", sh_clean = "No problems found ✓",
		sh_none_target = "Nothing to scan (code vault entries are skipped).", sh_tap_jump = "Tap an entry with a line number to jump to that line in the editor.",
		sh_meta = "%d lines · %s · sum %s", sh_ext_title = "↳ External script: %s",
		sh_sev_err = "ERROR", sh_sev_warn = "WARNING", sh_sev_info = "TIP", sh_line = "line %d",
		sh_e_comment = "Long comment is never closed", sh_e_string = "String is never closed (missing quote)", sh_e_long = "Long string [[ ]] is never closed",
		sh_s_extra_end = "Extra end", sh_s_extra_until = "Extra until", sh_s_end_repeat = "end closes a repeat (opened at line %d), use until",
		sh_s_until = "until does not match %s (opened at line %d)", sh_s_br_extra = "Extra bracket %s", sh_s_br_mismatch = "Bracket %s does not match %s (opened at line %d)",
		sh_s_missing_end = "Missing end/until for %s opened on this line", sh_s_br_open = "Bracket %s opened here is never closed",
		sh_nocompiler = "No loadstring available, so only block structure was checked (not full syntax).", sh_syntax = "Syntax: %s",
		sh_undef = "%s is not declared, it will be nil in the sandbox (used %d times)", sh_undef_svc = "%s is not declared. Add: local %s = game:GetService(\"%s\")",
		sh_undef_exec = "%s is an executor-only API, the Scarlet sandbox does not have it (it will be nil)", sh_glob = "Global %s is assigned without a local declaration",
		sh_blocked = "Service %s is blocked by the sandbox, the script will error when run", sh_wait = "%s() is legacy, prefer task.%s()",
		sh_inf = "Endless loop without wait/yield/break, it will freeze the game", sh_net = "Network call to: %s",
		sh_net_dyn = "Code is loaded from a dynamic URL (variable), cannot be checked in advance", sh_dynload = "loadstring gets a dynamic string, what it runs is unknown",
		sh_webhook = "Discord webhook URL found, data may be sent out", sh_cookie = "Roblox login cookie string found, very dangerous",
		sh_obf = "Signs of obfuscated code (%s)", sh_obf_esc = "lots of escape sequences", sh_obf_b64 = "very long base64 string", sh_obf_char = "many string.char calls",
		sh_pin = "Link points at branch %s, its content can change at any time. Pin it to a commit",
		sh_short = "Shortened link (%s), real target unknown", sh_private = "Skipped internal address: %s",
		sh_fetch_fail = "Could not download from %s (executor lacks HttpGet/request or the link is broken)", sh_too_big = "External script too large (%s), skipped",
		sh_changed = "Link content changed since the last scan (%s → %s)", sh_ext_limit = "Reached the limit of %d external scripts per scan",
		sh_depth = "Skipped deeply nested external script: %s", sh_runtime = "Last runtime error: %s",
		sh_ext_ok = "Downloaded external script from %s (%s), see results below", sh_empty = "Empty script",
		gh_sherlock = "10. Editor & Sherlock",
		rd_ui = "Change interface (Beta)",
		ui2_note = "You are on the new interface (Beta). Interface, Light/Dark and Color apply when you go back to the old interface (hold the logo > Change interface).",
		gh_ui2 = "11. New interface (Beta)",
		gb_ui2 = "Hold the logo for 1.5 s > tap Change interface (Beta) to switch to the new look. Tap the same button again to go back to the old interface. The old interface and all its settings are kept untouched. Tap the logo while 3rd or 1st person zoom is on to turn the zoom off (3rd person is now twice as far).",
		gb_sherlock = "Edit > the Sherlock chip opens a checker panel beside the GUI. Scan this skill / Scan all check syntax, undeclared variables, freezing loops, blocked services and dangerous signs (webhooks, cookies, obfuscation). Turn on Scan external scripts to download and analyze scripts loaded via loadstring(game:HttpGet(...)) without running them. Tap an entry with a line number to jump there. Setting > General has Monospace font, Line numbers, Smart Tab, Auto indent and Drag to resize.",
		st_loading = "Loading…", merr_type = "This ID is not audio (type: %s).",
		merr_load = "Could not load the music: the ID is private / blocked by Roblox or does not exist. Use a public audio ID, audio you uploaded yourself, or paste a .mp3 link (executor required).",
		merr_url = "This executor can't download links (needs writefile + getcustomasset).", merr_dl = "Could not download this link.",
		theme_light = "Light", theme_dark = "Dark", scheme_default = "Default (follows Light/Dark)",
		st_basic = "Basic", st_hacker = "Hacker", st_professional = "Professional", st_newbie = "Newbie", st_coder = "Coder", st_studio = "Scarlet Studio", st_instant = "Instant script",
		sc_bw = "White & black", sc_wr = "White & red", sc_rb = "Red & black", sc_wb = "Black & white", loop_off = "Off",
		autosave = "Auto save", reset = "Reset", reset_hint = "Restore defaults", setting_reset = "Settings · reset",
		sl_go = "GUI opacity", sl_lo = "Logo opacity", sl_ls = "Logo size", sl_gs = "GUI size", sl_bgo = "Background image opacity", sl_ry = "Ripple height (up/down)",
		img_bg = "Background image (image ID)", img_logo = "Logo image (image ID)", ph_img = "Image ID, e.g. 123456789",
		apply = "Apply", img_note = "Use an Image asset ID (not a Decal). Leave empty for default.",
		music_id = "Music (audio ID)", ph_music = "Audio ID or .mp3 link", play_pause = "Play / Pause",
		seek_back = "Rewind -10s", seek_fwd = "Forward +10s", sl_vol = "Volume", sl_spd = "Music speed", loop_music = "Repeat",
		st_playing = "Playing", st_paused = "Paused", st_stopped = "Stopped", st_none = "No music",
		offall_btn = "Turn off all scripts", offall_hint = "Off all", offall_running = "Running: %d script(s)",
		offall_done = "Turned off %d script(s) ✓", win_empty = "Empty",
		blocked = "Not allowed: %s", loadstring_str = "loadstring needs a string",
		no_loadstring = "loadstring is not available. Use an executor or set SCRIPT_COMPILER (Fiu/Rerubi).",
		no_setfenv = "Cannot sandbox the environment (setfenv); blocked.",
		sub_guide = "Guide",
		gh_open = "1. Open / close the GUI",
		gb_open = "Tap the round logo (or press RightShift) to open/close. Drag the logo or the top title bar to move things around. Hold the logo for 1.5 seconds (without dragging) to show the round mode menu.",
		gh_skill = "2. Turn skills on / off",
		gb_skill = "Pick an item in the left column, then tap a skill's switch to turn it on/off. A small dot next to an item's name means it has a skill running. If a skill errors, the message appears right under its switch.",
		gh_edit = "3. Add, rename, delete",
		gb_edit = "Tap the pencil icon in the title bar (next to the author name) to open Edit. Go to Edit > Items to add / rename / delete items. Go to Edit > Skills to do the same for skills (pick the item in the bar above). Tap × twice to delete. Names are limited to 24 characters.",
		gh_script = "4. Write a script for a skill",
		gh_vault = "Code box (copy)",
		gb_vault = "Edit > Skills: tap \"+ Add code box\" to create an entry that stores code. It has no on/off switch, only a copy icon: tap the row to copy the code to the clipboard. Paste the code in Edit > Script.",
		gb_script = "Edit > Script: pick an item and a skill, paste your Lua code into the box, then tap Save (checks syntax), Run (save and enable) or Stop.\nTurning a skill on = running its script, turning it off = stopping it and cleaning up.\nAvailable: connect(sig, fn), setProp(obj, name, value), onStop(fn), task.*, player. Instance.new, connect and setProp are cleaned up automatically when the skill is turned off.\nMax 30000 characters per skill. Requires an executor with loadstring.",
		gh_move = "5. Reorder",
		gb_move = "Press and hold for about 0.35 seconds on an item (left column) or a skill, then drag it to a new spot; a bright line shows where it will land. In Edit, hold the ≡ button and drag.",
		gh_float = "6. Pop out as its own window",
		gb_float = "In Edit > Items (or Skills), hold the ≡ button and drag it outside the GUI. The item/skill becomes a small window with switches and stays visible when the main GUI is closed.\nTo put it back: tap ← on the window, or drag the window onto the open main GUI, or tap ← next to its name in Edit.",
		gh_setting = "7. Settings",
		gb_setting = "General: auto save, reset, GUI/logo opacity and size.\nTheme: light/dark. Color and Loop: main color and color-cycling effects.\nImages: background and logo image by ID. Music: play audio by ID, seek, volume, speed.\nLanguage: Tiếng Việt / English. Off all: turn off every running script.",
		gh_save = "8. Saving",
		gb_save = "Turn on Settings > General > Auto save to keep your items, skills, scripts and settings for next time (only works on executors with writefile/readfile). If it is off, all changes are lost when you re-run the script.",
		gh_note = "9. Notes",
		gb_note = "Only run scripts you trust. The GUI sandbox is just a light safety layer; it blocks some services such as HttpService, DataStoreService and CoreGui. If something looks wrong, tap Off all or re-run the script to reload the GUI.",
	},
}
local function T(k, ...)
	local s = (LANG[set.lang] and LANG[set.lang][k]) or LANG.vi[k] or k
	if select("#", ...) > 0 then return string.format(s, ...) end
	return s
end

------------------------------------------------------------------ MÀU
local function C(r, g, b) return Color3.fromRGB(r, g, b) end
local W, K = C(255, 255, 255), C(0, 0, 0)

local THEMES = {
	light = { bg = W, ink = C(26, 18, 22), mute = C(122, 106, 112), accent = C(232, 51, 74), on = W,
		line = C(26, 18, 22), lineT = 0.88, panelC = W, panelT = 0.45, panel2C = W, panel2T = 0.2, off = C(216, 208, 211) },
	dark = { bg = C(15, 11, 13), ink = C(243, 236, 238), mute = C(164, 149, 155), accent = C(255, 69, 96), on = W,
		line = W, lineT = 0.86, panelC = W, panelT = 0.95, panel2C = W, panel2T = 0.92, off = C(59, 50, 54) },
}

local SCHEME_ORDER = { "bw", "wr", "rb", "wb" }
local SCHEMES = {
	bw = { label = "Trắng đen", sw = { W, K }, v = { bg = W, ink = K, mute = C(102, 102, 102), accent = K, on = W,
		line = K, lineT = 0.84, panelC = K, panelT = 0.97, panel2C = K, panel2T = 0.95, off = C(212, 212, 212) } },
	wr = { label = "Trắng đỏ", sw = { W, C(232, 51, 74) }, v = THEMES.light },
	rb = { label = "Đỏ đen", sw = { C(232, 51, 74), K }, v = { bg = C(232, 51, 74), ink = K, mute = C(61, 10, 18), accent = K, on = W,
		line = K, lineT = 0.72, panelC = W, panelT = 0.86, panel2C = W, panel2T = 0.78, off = C(168, 34, 50) } },
	wb = { label = "Đen trắng", sw = { K, W }, v = { bg = K, ink = W, mute = C(170, 170, 170), accent = W, on = K,
		line = W, lineT = 0.8, panelC = W, panelT = 0.94, panel2C = W, panel2T = 0.9, off = C(58, 58, 58) } },
}

local STYLE_ORDER = { "basic", "hacker", "professional", "newbie", "coder", "studio", "instant" }
local function sv(bg, ink, mute, acc, on, line, pc, pt, p2t, off)
	return { bg = bg, ink = ink, mute = mute, accent = acc, on = on, line = line, lineT = 0.8,
		panelC = pc, panelT = pt, panel2C = pc, panel2T = p2t, off = off }
end
local STYLES = {
	basic = { sw = { W, C(232, 51, 74) } },
	hacker = { sw = { K, C(0, 255, 70) }, v = sv(C(3, 10, 5), C(0, 255, 70), C(0, 140, 50), C(0, 255, 70), K, C(0, 255, 70), C(0, 255, 70), 0.93, 0.9, C(10, 60, 25)) },
	professional = { sw = { C(28, 36, 52), C(90, 140, 220) }, v = sv(C(24, 30, 44), C(228, 233, 242), C(142, 154, 176), C(90, 140, 220), W, W, W, 0.94, 0.9, C(60, 70, 92)) },
	newbie = { sw = { C(255, 244, 214), C(255, 150, 40) }, v = sv(C(255, 247, 224), C(60, 40, 20), C(150, 120, 90), C(255, 150, 40), W, C(60, 40, 20), W, 0.4, 0.2, C(235, 215, 180)) },
	coder = { sw = { C(30, 30, 46), C(203, 166, 247) }, v = sv(C(30, 30, 46), C(205, 214, 244), C(127, 132, 156), C(203, 166, 247), C(30, 30, 46), W, W, 0.94, 0.9, C(69, 71, 90)) },
	-- Scarlet Studio: nền tím đêm, nhấn đỏ scarlet (theo bản thiết kế HTML)
	studio = { sw = { C(19, 17, 26), C(255, 77, 94) }, v = sv(C(19, 17, 26), C(232, 228, 240), C(138, 131, 153), C(255, 77, 94), C(26, 11, 14), W, C(42, 37, 53), 0.3, 0.5, C(52, 46, 66)) },
	instant = { sw = { W, C(20, 110, 255) }, v = sv(W, C(15, 20, 30), C(110, 120, 135), C(20, 110, 255), W, K, W, 0.3, 0.1, C(220, 225, 232)) },
}

local STYLE_LAY = {
	basic = { side = "l", w = 0.28, rh = 36, ts = 16, rad = 10, gap = 6, top = true },
	hacker = { side = "l", w = 0.20, rh = 28, ts = 14, rad = 2, gap = 3, top = false, font = Enum.Font.Code },
	professional = { side = "l", w = 0.25, rh = 34, ts = 15, rad = 6, gap = 4, top = false },
	newbie = { side = "l", w = 0.34, rh = 46, ts = 19, rad = 16, gap = 10, top = true },
	coder = { side = "r", w = 0.24, rh = 30, ts = 15, rad = 4, gap = 3, top = true, font = Enum.Font.Code },
	studio = { side = "l", w = 0.27, rh = 34, ts = 14, rad = 10, gap = 4, top = true, font = Enum.Font.GothamMedium },
	instant = { side = "r", w = 0.20, rh = 30, ts = 14, rad = 8, gap = 3, top = true, startEdit = true },
}
-- V7.2: bố cục giao diện mới (không nằm trong STYLE_ORDER nên không hiện ở mục Giao diện cũ)
STYLE_LAY.modern = { side = "l", w = 0.25, rh = 40, ts = 15, rad = 12, gap = 6, top = true, font = Enum.Font.GothamMedium,
	inset = 8, card = 14, bh = 44, gr = 20 }
local function LAY() if set.ui2 then return STYLE_LAY.modern end return STYLE_LAY[set.style] or STYLE_LAY.basic end
local query = ""
local function qmatch(x) return query == "" or tostring(x):lower():find(query, 1, true) ~= nil end
local SH = 32

local LOOP_ORDER = { "red", "black", "white", "rainbow" }
local LOOPS = {
	red = { label = "Loop red", a = C(125, 0, 22), b = C(255, 69, 96), on = W, colors = { C(125, 0, 22), C(255, 69, 96) } },
	black = { label = "Loop black", a = K, b = C(107, 96, 100), on = W, colors = { K, C(107, 96, 100) } },
	white = { label = "Loop white", a = W, b = C(169, 159, 163), on = K, colors = { W, C(169, 159, 163) } },
	rainbow = { label = "Loop rainbow", a = C(224, 32, 63), b = C(224, 32, 63), on = W,
		colors = { C(224, 32, 63), C(232, 106, 0), C(184, 138, 0), C(20, 160, 76), C(10, 111, 224), C(142, 63, 208) } },
}

RAD.X.modern = { bg = C(13, 15, 28), ink = C(236, 239, 252), mute = C(139, 146, 176), accent = C(124, 156, 255), accent2 = C(196, 132, 255),
	on = C(10, 12, 24), line = W, lineT = 0.88, panelC = C(30, 34, 64), panelT = 0.3, panel2C = C(44, 50, 92), panel2T = 0.4, off = C(52, 58, 92) }
-- palette hiện tại
local P = {}
local function lum(c)
	local function f(v) return v <= 0.03928 and v / 12.92 or ((v + 0.055) / 1.055) ^ 2.4 end
	return 0.2126 * f(c.R) + 0.7152 * f(c.G) + 0.0722 * f(c.B)
end
local function contrast(a, b)
	local la, lb = lum(a), lum(b)
	if la < lb then la, lb = lb, la end
	return (la + 0.05) / (lb + 0.05)
end
local function computePalette()
	for k, v in pairs(THEMES[set.theme] or THEMES.light) do P[k] = v end
	local sc = SCHEMES[set.scheme]
	if sc then for k, v in pairs(sc.v) do P[k] = v end end
	local stl = STYLES[set.style]
	if stl and stl.v then for k, v in pairs(stl.v) do P[k] = v end end
	if set.ui2 then for k, v in pairs(RAD.X.modern) do P[k] = v end end   -- V7.2: giao diện mới ghi đè bảng màu
	P.knobOff = W
	local lp = LOOPS[set.loop]
	if lp then
		P.accent, P.on = lp.a, lp.on
		P.border, P.borderT = lp.a, 0.2
	else
		P.border, P.borderT = P.line, P.lineT
	end
	-- Màu chữ cho ô nhập (code, tên, ID...): nền thực tế = bg + panel + panel2 chồng lên nhau.
	-- Nếu chữ "ink" không đủ tương phản với nền đó thì tự đổi sang đen/trắng để không bao giờ bị mất chữ.
	local eff = P.bg:Lerp(P.panelC, 1 - P.panelT)
	eff = eff:Lerp(P.panel2C, 1 - P.panel2T)
	local ink = P.ink
	if contrast(ink, eff) < 4.5 then
		ink = (contrast(W, eff) >= contrast(K, eff)) and W or K
	end
	P.codeInk = ink
	P.codeMute = (contrast(P.mute, eff) >= 3) and P.mute or ink:Lerp(eff, 0.4)
end
computePalette()

------------------------------------------------------------------ BIND THEME
local binds = { static = {}, list = {}, skills = {}, win = {} }
local scope = "static"

local function applyB(e)
	pcall(function() e.i[e.p] = P[e.k] end)
end
local function bind(inst, prop, key)
	local e = { i = inst, p = prop, k = key }
	table.insert(binds[scope], e)
	applyB(e)
	return e
end
local function rebind(e, key)
	e.k = key
	applyB(e)
end
local function bindBg(o, c, t)
	bind(o, "BackgroundColor3", c)
	bind(o, "BackgroundTransparency", t)
end
local function applyAll()
	for _, l in pairs(binds) do
		for _, e in ipairs(l) do applyB(e) end
	end
end

------------------------------------------------------------------ TIỆN ÍCH UI
local function new(class, props, parent)
	local o = Instance.new(class)
	if o:IsA("GuiObject") then o.BorderSizePixel = 0 end
	if o:IsA("TextButton") then o.AutoButtonColor = false end
	for k, v in pairs(props or {}) do o[k] = v end
	if parent then o.Parent = parent end
	return o
end
local function corner(p, r) new("UICorner", { CornerRadius = UDim.new(0, r) }, p) end
local function stroke(p)
	local s = new("UIStroke", { Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, p)
	bind(s, "Color", "line")
	bind(s, "Transparency", "lineT")
	return s
end
local function textLabel(parent, text, key, size, font, align)
	local l = new("TextLabel", {
		BackgroundTransparency = 1, Text = text, Font = font or FONT, TextSize = size or 15,
		TextXAlignment = align or Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
	}, parent)
	bind(l, "TextColor3", key)
	return l
end
local function grad(colors)
	local n, kp = #colors, {}
	for i, c in ipairs(colors) do kp[i] = ColorSequenceKeypoint.new((i - 1) / (n - 1), c) end
	return ColorSequence.new(kp)
end
local function hard(a, b)
	return ColorSequence.new({
		ColorSequenceKeypoint.new(0, a), ColorSequenceKeypoint.new(0.5, a),
		ColorSequenceKeypoint.new(0.501, b), ColorSequenceKeypoint.new(1, b),
	})
end
local function put(container, obj)
	local n = (container:GetAttribute("n") or 0) + 1
	container:SetAttribute("n", n)
	obj.LayoutOrder = n
	obj.Parent = container
end
-- Dựng 1 dòng giao diện an toàn: nếu dòng đó lỗi thì hiện dòng báo lỗi, các dòng khác vẫn hiện
local function putSafe(container, build)
	local ok, obj = pcall(build)
	if not ok or typeof(obj) ~= "Instance" then
		warn("[Scarlet] UI build error: " .. tostring(obj))
		obj = textLabel(nil, "⚠ " .. tostring(obj), "accent", 14)
		obj.Size = UDim2.new(1, 0, 0, 44)
		obj.TextWrapped = true
		obj.TextTruncate = Enum.TextTruncate.None
		obj.TextYAlignment = Enum.TextYAlignment.Top
	end
	put(container, obj)
	return obj
end
local function clear(c)
	for _, ch in ipairs(c:GetChildren()) do
		if not ch:IsA("UIListLayout") and not ch:IsA("UIPadding") then ch:Destroy() end
	end
	c:SetAttribute("n", 0)
end
local function isPress(i)
	return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch
end
-- Toạ độ con trỏ cùng hệ với ScreenGui (IgnoreGuiInset = true).
-- Chuột: GetMouseLocation đã tính sẵn top bar nên không bị lệch. Cảm ứng: InputObject.Position + inset.
local function ptr(i)
	local t = i.UserInputType
	if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.MouseMovement or t == Enum.UserInputType.MouseButton2 then
		local ok, m = pcall(function() return UIS:GetMouseLocation() end)
		if ok and m then return m.X, m.Y end
	end
	local ins = GuiService:GetGuiInset()
	return i.Position.X + ins.X, i.Position.Y + ins.Y
end

------------------------------------------------------------------ LƯU / TẢI
local canFS = type(writefile) == "function" and type(readfile) == "function" and type(isfile) == "function"
local function save()
	if not set.autosave or not canFS then return end
	pcall(function()
		writefile(SAVE_FILE, HttpService:JSONEncode({ items = items, folders = folders, set = set, lpos = (not logoHome) and lpos or nil, gpos = (not guiHome) and gpos or nil }))
	end)
end
local function deleteSave()
	if canFS and type(delfile) == "function" then pcall(delfile, SAVE_FILE) end
end
local function load()
	if not canFS then return nil end
	local ok, d = pcall(function()
		if isfile(SAVE_FILE) then return HttpService:JSONDecode(readfile(SAVE_FILE)) end
	end)
	if ok and type(d) == "table" and type(d.set) == "table" and d.set.autosave then
		set = copy(DEF)
		for k, v in pairs(d.set) do set[k] = v end
		folders = {}
		if type(d.folders) == "table" then
			for _, f in ipairs(d.folders) do
				if type(f) == "table" and tonumber(f.id) then
					folders[#folders + 1] = { id = tonumber(f.id), name = tostring(f.name or ""), open = f.open ~= false }
				end
			end
		end
		if type(d.items) == "table" and #d.items > 0 then
			items = {}
			for i, it in ipairs(d.items) do
				local sk = {}
				for j, k in ipairs(it.skills or {}) do
					sk[j] = { name = tostring(k.name or ""), on = k.on == true, code = tostring(k.code or ""):sub(1, MAX_CODE), vault = k.vault == true,
						detached = k.detached == true, wx = tonumber(k.wx), wy = tonumber(k.wy) }
				end
				items[i] = { name = tostring(it.name or ""), skills = sk,
					detached = it.detached == true, wx = tonumber(it.wx), wy = tonumber(it.wy), folder = tonumber(it.folder) }
			end
		end
		return d
	end
	return nil
end
local saved = load()
computePalette()

------------------------------------------------------------------ SCRIPT RUNNER
-- Chạy script Lua của người chơi trong môi trường hạn chế (phía client).
-- Đây là sandbox "mềm": KHÔNG thay thế việc kiểm tra ở server.
local BLOCKED = {
	HttpService = true, MarketplaceService = true, DataStoreService = true, MessagingService = true,
	TeleportService = true, ScriptContext = true, CoreGui = true, LogService = true, AssetService = true,
}
local running, lastErr = {}, {}

local compile   -- khai báo trước (định nghĩa bên dưới) để loadstring trong sandbox dùng được

local function makeEnv(st, skillName)
	local function guard(name)
		if BLOCKED[name] then error(T("blocked", tostring(name)), 3) end
	end
	local gp = setmetatable({}, {
		__index = function(_, k)
			guard(k)
			local v = game[k]
			if type(v) == "function" then return function(_, ...) return v(game, ...) end end
			return v
		end,
		__tostring = function() return "Game" end,
	})
	gp.GetService = function(_, n) guard(n) return game:GetService(n) end
	gp.service = gp.GetService
	gp.FindService = function(_, n) guard(n) return game:FindService(n) end

	local function tracked(fn)
		return function(...)
			local th = fn(...)
			table.insert(st.threads, th)
			return th
		end
	end
	local tk = {
		wait = task.wait, cancel = task.cancel,
		spawn = tracked(task.spawn), defer = tracked(task.defer),
		delay = function(t, f, ...) local th = task.delay(t, f, ...) table.insert(st.threads, th) return th end,
	}
	local tag = "[Scarlet · " .. skillName .. "]"
	local privG = {}
	local env
	env = {
		game = gp, workspace = gp:GetService("Workspace"), task = tk, wait = task.wait,
		player = Players.LocalPlayer, skillName = skillName,
		print = function(...) print(tag, ...) end,
		warn = function(...) warn(tag, ...) end,
		connect = function(sig, fn)
			local c = sig:Connect(fn)
			if st.dead then c:Disconnect() return c end
			table.insert(st.stops, function() c:Disconnect() end)
			return c
		end,
		onStop = function(fn) table.insert(st.stops, fn) end,
		-- Đổi thuộc tính và tự khôi phục giá trị cũ khi tắt skill
		setProp = function(inst, prop, value)
			local old = inst[prop]
			inst[prop] = value
			if st.dead then pcall(function() inst[prop] = old end) return end
			table.insert(st.stops, function() inst[prop] = old end)
		end,
		math = math, string = string, table = table, utf8 = utf8,
		os = { time = os.time, clock = os.clock, date = os.date },
		pairs = pairs, ipairs = ipairs, next = next, select = select, type = type, typeof = typeof,
		tostring = tostring, tonumber = tonumber, pcall = pcall, xpcall = xpcall, error = error,
		assert = assert, unpack = table.unpack, rawget = rawget, rawset = rawset, rawequal = rawequal,
		setmetatable = setmetatable, getmetatable = getmetatable,
		Vector2 = Vector2, Vector3 = Vector3, CFrame = CFrame, Color3 = Color3, UDim = UDim, UDim2 = UDim2,
		-- Instance.new: vật thể do script tạo ra sẽ tự bị xoá khi tắt skill
		Instance = {
			new = function(...)
				local o = Instance.new(...)
				if st.dead then pcall(function() o:Destroy() end) return o end
				table.insert(st.created, o)
				return o
			end,
		},
		Enum = Enum, TweenInfo = TweenInfo, Random = Random, Ray = Ray, Rect = Rect,
		NumberRange = NumberRange, NumberSequence = NumberSequence, ColorSequence = ColorSequence,
		BrickColor = BrickColor,
		tick = tick, time = time, bit32 = bit32,
		spawn = tk.spawn, delay = tk.delay,
		RaycastParams = RaycastParams, OverlapParams = OverlapParams, Region3 = Region3,
		NumberSequenceKeypoint = NumberSequenceKeypoint, ColorSequenceKeypoint = ColorSequenceKeypoint,
		DateTime = DateTime, Font = Font, PhysicalProperties = PhysicalProperties, Axes = Axes, Faces = Faces,
		_G = privG, shared = privG,
		-- getgenv/getrenv/getfenv trả về chính môi trường sandbox của skill (không phải môi trường thật)
		getgenv = function() return env end, getrenv = function() return env end, getfenv = function() return env end,
	}
	-- loadstring chạy NGAY TRONG sandbox: code nạp vào dùng chung môi trường, connect/Instance.new
	-- của nó cũng được theo dõi và tự dọn khi tắt skill. Dùng được kiểu loadstring(game:HttpGet(url))()
	env.loadstring = function(code, chunk)
		if type(code) ~= "string" then return nil, T("loadstring_str") end
		local fn, err = compile(code, chunk or "=loadstring", env)
		if not fn then return nil, tostring(err) end
		return fn
	end
	return env
end

function compile(code, chunk, env)
	if SCRIPT_COMPILER then return SCRIPT_COMPILER(code, chunk, env) end
	local ls = loadstring
	if type(ls) ~= "function" then
		local ok, g = pcall(function() return getgenv and getgenv().loadstring end)
		if ok and type(g) == "function" then ls = g end
	end
	if type(ls) ~= "function" then
		return nil, T("no_loadstring")
	end
	local sf = type(setfenv) == "function" and setfenv
	if not sf and type(debug) == "table" and type(debug.setfenv) == "function" then sf = debug.setfenv end

	-- Cách 1: setfenv (executor nào có)
	if sf then
		local fn, err = ls(code, chunk)
		if not fn then return nil, err end
		if pcall(sf, fn, env) then return fn end
	end

	-- Cách 2 (không cần setfenv): biến các tên trong sandbox thành biến local ở đầu chunk,
	-- rồi truyền giá trị vào bằng "...". Không thêm dòng mới nên số dòng báo lỗi vẫn đúng.
	local names, vals, n = {}, {}, 0
	local KW = { ["and"]=1, ["break"]=1, ["do"]=1, ["else"]=1, ["elseif"]=1, ["end"]=1, ["false"]=1, ["for"]=1,
		["function"]=1, ["if"]=1, ["in"]=1, ["local"]=1, ["nil"]=1, ["not"]=1, ["or"]=1, ["repeat"]=1,
		["return"]=1, ["then"]=1, ["true"]=1, ["until"]=1, ["while"]=1, ["continue"]=1 }
	for k, v in pairs(env) do
		if type(k) == "string" and k:match("^[%a_][%w_]*$") and not KW[k] and n < 180 then
			n = n + 1
			names[n], vals[n] = k, v
		end
	end
	local fn, err = ls("local " .. table.concat(names, ",") .. "=... " .. code, chunk)
	if not fn then return nil, err end
	return function(...)
		return fn(table.unpack(vals, 1, n))
	end
end

local function stopSkill(k)
	lastErr[k] = nil
	local st = running[k]
	if not st then return end
	running[k] = nil
	RAD.X.t0[k] = nil
	st.dead = true
	for _, th in ipairs(st.threads) do pcall(task.cancel, th) end
	for i = #st.stops, 1, -1 do pcall(st.stops[i]) end
	for i = #st.created, 1, -1 do
		local o = st.created[i]
		pcall(function() o:Destroy() end)
	end
	st.stops, st.threads, st.created = {}, {}, {}
end

local function startSkill(k, itemName)
	if k.vault then return true end   -- kho code: không chạy
	stopSkill(k)
	local code = tostring(k.code or "")
	if code:match("^%s*$") then return true end
	local st = { stops = {}, threads = {}, created = {}, dead = false }
	local chunk = "=" .. (k.name ~= "" and k.name or "skill")
	local fn, err = compile(code, chunk, makeEnv(st, k.name))
	if not fn then
		lastErr[k] = tostring(err)
		return false, err
	end
	running[k] = st
	RAD.X.t0[k] = os.clock()
	local th = task.spawn(function()
		local ok, e = pcall(fn)
		if not ok then
			lastErr[k] = tostring(e)
			warn("[Scarlet] " .. tostring(e))
		end
	end)
	table.insert(st.threads, th)
	return true
end

------------------------------------------------------------------ V7.1: LÕI PHÂN TÍCH (Sherlock) + TAB THÔNG MINH
-- Toàn bộ nằm trong khối do..end và gắn vào bảng RAD.X để không tốn thêm biến local cấp cao (giới hạn 200 của Luau).
do
	local X = RAD.X

	local KW = {}
	for w in ("and break do else elseif end false for function if in local nil not or repeat return then true until while"):gmatch("%a+") do KW[w] = true end
	local OP3 = { ["..."] = true, ["..="] = true }
	local OP2 = { ["=="] = true, ["~="] = true, ["<="] = true, [">="] = true, [".."] = true, ["::"] = true, ["->"] = true,
		["+="] = true, ["-="] = true, ["*="] = true, ["/="] = true, ["//"] = true, ["%="] = true, ["^="] = true }

	------------------------------------------------------------ checksum (không phải mã hoá, chỉ để nhận biết nội dung đổi)
	function X.hash(s)
		local h1, h2 = 5381, 52711
		local len, i = #s, 1
		while i <= len do
			local j = math.min(len, i + 199)
			local t = { s:byte(i, j) }
			for q = 1, #t do
				h1 = (h1 * 33 + t[q]) % 4294967296
				h2 = (h2 * 131 + t[q]) % 4294967291
			end
			i = j + 1
		end
		return string.format("%08x", h1), string.format("%08x", h2)
	end

	------------------------------------------------------------ lexer
	function X.lex(src)
		local K, V, L, errs = {}, {}, {}, {}
		local n, i, len, line = 0, 1, #src, 1
		local function push(k, v, l) n = n + 1 K[n], V[n], L[n] = k, v, l end
		local function countNL(a, b)
			local c, p = 0, a
			while true do
				local q = src:find("\n", p, true)
				if not q or q > b then break end
				c = c + 1
				p = q + 1
			end
			return c
		end
		while i <= len do
			local b = src:byte(i)
			if b == 10 then
				line = line + 1
				i = i + 1
			elseif b == 32 or b == 9 or b == 13 then
				i = i + 1
			elseif b == 45 and src:byte(i + 1) == 45 then
				local eq = src:match("^%-%-%[(=*)%[", i)
				if eq then
					local e1, e2 = src:find("]" .. eq .. "]", i, true)
					if not e1 then
						errs[#errs + 1] = { line, "sh_e_comment" }
						i = len + 1
					else
						line = line + countNL(i, e2)
						i = e2 + 1
					end
				else
					local e = src:find("\n", i, true)
					i = e or (len + 1)
				end
			elseif b == 34 or b == 39 then
				local q = string.char(b)
				local j, startLine = i + 1, line
				while true do
					local p = src:find("[\\\n" .. q .. "]", j)
					if not p then
						errs[#errs + 1] = { startLine, "sh_e_string" }
						i = len + 1
						break
					end
					local c = src:sub(p, p)
					if c == "\\" then
						if src:sub(p + 1, p + 1) == "\n" then line = line + 1 end
						j = p + 2
					elseif c == "\n" then
						errs[#errs + 1] = { startLine, "sh_e_string" }
						i = p
						break
					else
						push("s", src:sub(i + 1, p - 1), startLine)
						i = p + 1
						break
					end
				end
			elseif b == 96 then
				local j, startLine = i + 1, line
				while true do
					local p = src:find("[\\`]", j)
					if not p then
						errs[#errs + 1] = { startLine, "sh_e_string" }
						i = len + 1
						break
					end
					if src:sub(p, p) == "\\" then
						j = p + 2
					else
						push("s", src:sub(i + 1, p - 1), startLine)
						line = line + countNL(i, p)
						i = p + 1
						break
					end
				end
			elseif b == 91 and src:match("^%[=*%[", i) then
				local eq = src:match("^%[(=*)%[", i)
				local e1, e2 = src:find("]" .. eq .. "]", i, true)
				if not e1 then
					errs[#errs + 1] = { line, "sh_e_long" }
					i = len + 1
				else
					push("s", src:sub(i + #eq + 2, e1 - 1), line)
					line = line + countNL(i, e2)
					i = e2 + 1
				end
			elseif (b >= 48 and b <= 57) or (b == 46 and (src:byte(i + 1) or 0) >= 48 and (src:byte(i + 1) or 0) <= 57) then
				local m = src:match("^0[xX][%x_]+", i) or src:match("^0[bB][01_]+", i)
				if not m then
					m = src:match("^%d[%d_]*%.?[%d_]*", i) or src:match("^%.%d[%d_]*", i)
					local ex = src:match("^[eE][%+%-]?%d+", i + #m)
					if ex then m = m .. ex end
				end
				push("d", m, line)
				i = i + #m
			elseif (b >= 65 and b <= 90) or (b >= 97 and b <= 122) or b == 95 then
				local m = src:match("^[%w_]+", i)
				push(KW[m] and "k" or "n", m, line)
				i = i + #m
			else
				local s3, s2 = src:sub(i, i + 2), src:sub(i, i + 1)
				if OP3[s3] then
					push("o", s3, line)
					i = i + 3
				elseif OP2[s2] then
					push("o", s2, line)
					i = i + 2
				else
					push("o", string.char(b), line)
					i = i + 1
				end
			end
		end
		return { K = K, V = V, L = L, n = n, errs = errs }
	end

	------------------------------------------------------------ cấu trúc khối + vòng lặp vô hạn
	local EXPR_PREV = {}
	for w in ("= ( , { [ + - * / .. == ~= < > <= >= return and or not % ^"):gmatch("%S+") do EXPR_PREV[w] = true end
	local YIELD = { wait = true, Wait = true, WaitForChild = true, yield = true, Yield = true, sleep = true }
	local CLOSE = { [")"] = "(", ["]"] = "[", ["}"] = "{" }

	local function hasYield(lx, a, b)
		for i = a, b do
			local k, v = lx.K[i], lx.V[i]
			if (k == "n" and YIELD[v]) or (k == "k" and (v == "break" or v == "return")) then return true end
		end
		return false
	end

	-- trả về: lỗi cấu trúc { line, key, ... }, vòng lặp vô hạn { line }
	function X.structure(lx)
		local K, V, L, n = lx.K, lx.V, lx.L, lx.n
		local errs, loops, st, br = {}, {}, {}, {}
		local pendingInf
		for i = 1, n do
			local k, v, l = K[i], V[i], L[i]
			if k == "k" then
				if v == "while" then
					if K[i + 1] == "k" and V[i + 1] == "true" and K[i + 2] == "k" and V[i + 2] == "do" then pendingInf = i + 2 end
				elseif v == "function" or v == "repeat" or v == "do" then
					st[#st + 1] = { v, l, i, pendingInf == i }
				elseif v == "if" then
					local isExpr = i > 1 and K[i - 1] ~= "s" and EXPR_PREV[V[i - 1]]
					if not isExpr then st[#st + 1] = { v, l, i, false } end
				elseif v == "end" then
					local top = st[#st]
					if not top then
						errs[#errs + 1] = { l, "sh_s_extra_end" }
					else
						st[#st] = nil
						if top[1] == "repeat" then errs[#errs + 1] = { l, "sh_s_end_repeat", top[2] } end
						if top[4] and not hasYield(lx, top[3], i) then loops[#loops + 1] = { top[2] } end
					end
				elseif v == "until" then
					local top = st[#st]
					if not top then
						errs[#errs + 1] = { l, "sh_s_extra_until" }
					else
						st[#st] = nil
						if top[1] ~= "repeat" then
							errs[#errs + 1] = { l, "sh_s_until", top[1], top[2] }
						elseif K[i + 1] == "k" and V[i + 1] == "false" and not hasYield(lx, top[3], i) then
							loops[#loops + 1] = { top[2] }
						end
					end
				end
			elseif k == "o" then
				if v == "(" or v == "[" or v == "{" then
					br[#br + 1] = { v, l }
				elseif CLOSE[v] then
					local top = br[#br]
					if not top then
						errs[#errs + 1] = { l, "sh_s_br_extra", v }
					else
						br[#br] = nil
						if top[1] ~= CLOSE[v] then errs[#errs + 1] = { l, "sh_s_br_mismatch", v, top[1], top[2] } end
					end
				end
			end
		end
		for j = #st, math.max(1, #st - 2), -1 do errs[#errs + 1] = { st[j][2], "sh_s_missing_end", st[j][1] } end
		for j = #br, math.max(1, #br - 2), -1 do errs[#errs + 1] = { br[j][2], "sh_s_br_open", br[j][1] } end
		return errs, loops
	end

	------------------------------------------------------------ tên đã khai báo / tên chưa khai báo
	-- Không phân tích phạm vi (scope), chỉ gom mọi nơi khai báo. Đủ để bắt lỗi "dùng biến chưa có" mà ít báo nhầm.
	function X.names(lx, known)
		local K, V, L, n = lx.K, lx.V, lx.L, lx.n
		local decl, assigned, undef = {}, {}, {}
		for i = 1, n do
			local k, v = K[i], V[i]
			if k == "k" and v == "local" then
				local j = i + 1
				if K[j] == "k" and V[j] == "function" then
					if K[j + 1] == "n" then decl[V[j + 1]] = true end
				else
					while K[j] == "n" do
						decl[V[j]] = true
						j = j + 1
						if K[j] == "o" and V[j] == ":" then
							local depth = 0
							j = j + 1
							while j <= n do
								local tk, tv = K[j], V[j]
								if tk == "o" and (tv == "<" or tv == "(" or tv == "{") then
									depth = depth + 1
								elseif tk == "o" and (tv == ">" or tv == ")" or tv == "}") then
									depth = depth - 1
								elseif depth <= 0 and ((tk == "o" and (tv == "," or tv == "=")) or L[j] ~= L[j - 1]) then
									break
								end
								j = j + 1
							end
						end
						if K[j] == "o" and V[j] == "," then j = j + 1 else break end
					end
				end
			elseif k == "k" and v == "function" then
				local j = i + 1
				if K[j] == "n" then
					if not (K[j + 1] == "o" and (V[j + 1] == "." or V[j + 1] == ":")) then decl[V[j]] = true end
					j = j + 1
					while K[j] == "o" and (V[j] == "." or V[j] == ":") and K[j + 1] == "n" do
						if V[j] == ":" then decl["self"] = true end
						j = j + 2
					end
				end
				if K[j] == "o" and V[j] == "(" then
					local depth, expect = 0, false
					while j <= n do
						local tk, tv = K[j], V[j]
						if tk == "o" and tv == "(" then
							depth = depth + 1
							expect = (depth == 1)
						elseif tk == "o" and tv == ")" then
							depth = depth - 1
							if depth <= 0 then break end
						elseif tk == "o" and tv == "," and depth == 1 then
							expect = true
						elseif tk == "n" and expect and depth == 1 then
							decl[tv] = true
							expect = false
						elseif tk == "o" and tv == "..." then
							expect = false
						end
						j = j + 1
					end
				end
			elseif k == "k" and v == "for" then
				local j = i + 1
				while K[j] == "n" do
					decl[V[j]] = true
					j = j + 1
					if K[j] == "o" and V[j] == "," then j = j + 1 else break end
				end
			end
		end
		-- lượt 2: tìm tên được gán (biến toàn cục của script) và tên được dùng
		local br = {}
		local uses = {}
		for i = 1, n do
			local k, v = K[i], V[i]
			if k == "o" then
				if v == "(" or v == "[" or v == "{" then
					br[#br + 1] = v
				elseif v == ")" or v == "]" or v == "}" then
					br[#br] = nil
				end
			elseif k == "n" then
				local pk, pv, nk, nv = K[i - 1], V[i - 1], K[i + 1], V[i + 1]
				local isField = (pk == "o" and (pv == "." or pv == ":" or pv == "::")) or (pk == "k" and pv == "goto")
				local isKey = br[#br] == "{" and nk == "o" and (nv == "=" or nv == ":") and pk == "o" and (pv == "{" or pv == "," or pv == ";")
				if not isField and not isKey then
					if nk == "o" and (nv == "=" or nv == "+=" or nv == "-=" or nv == "*=" or nv == "/=" or nv == "..=") and not decl[v] and not known[v] then
						if not assigned[v] then assigned[v] = L[i] end
					end
					uses[#uses + 1] = i
				end
			end
		end
		for _, i in ipairs(uses) do
			local v = V[i]
			if not decl[v] and not known[v] and not assigned[v] and v ~= "self" and v ~= "continue" and v ~= "type" and v ~= "export" then
				local u = undef[v]
				if u then u[2] = u[2] + 1 else undef[v] = { L[i], 1 } end
			end
		end
		return undef, assigned
	end

	------------------------------------------------------------ dữ liệu cho lint
	local SERVICES = {}
	for w in ("Players RunService UserInputService TweenService ReplicatedStorage Lighting StarterGui SoundService Debris CollectionService ContextActionService GuiService Workspace PathfindingService TextService VirtualUser Teams StarterPlayer StarterPack ReplicatedFirst Stats ProximityPromptService PhysicsService VirtualInputManager"):gmatch("%a+") do SERVICES[w] = true end
	local EXECAPI = {}
	for w in ("getgenv getrenv getreg getgc getconnections hookfunction hookmetamethod newcclosure checkcaller getrawmetatable setrawmetatable setreadonly isreadonly firesignal fireclickdetector firetouchinterest fireproximityprompt setclipboard toclipboard writefile readfile appendfile delfile isfile makefolder listfiles request http_request syn queue_on_teleport getcustomasset decompile saveinstance identifyexecutor getscripts getloadedmodules getnilinstances isrbxactive mouse1click keypress keyrelease Drawing gethui cloneref clonefunction"):gmatch("%S+") do EXECAPI[w] = true end
	local SHORT = {}
	for w in ("bit.ly tinyurl.com t.co cutt.ly goo.gl rebrand.ly is.gd ow.ly shorturl.at tiny.cc"):gmatch("%S+") do SHORT[w] = true end

	function X.rawCompile(code)
		if SCRIPT_COMPILER then
			local ok, fn, err = pcall(SCRIPT_COMPILER, code, "=sherlock", {})
			if ok and fn then return true end
			return false, tostring(ok and err or fn)
		end
		local ls = loadstring
		if type(ls) ~= "function" then
			local ok, g = pcall(function() return getgenv and getgenv().loadstring end)
			if ok and type(g) == "function" then ls = g end
		end
		if type(ls) ~= "function" then return nil, "no compiler" end
		local ok, fn, err = pcall(ls, code, "=sherlock")
		if ok and fn then return true end
		return false, tostring(ok and err or fn)
	end

	function X.known()
		if X._known then return X._known end
		local set_ = {}
		local ok, env = pcall(makeEnv, { stops = {}, threads = {}, created = {}, dead = true }, "sherlock")
		if ok and type(env) == "table" then
			for k in pairs(env) do
				if type(k) == "string" then set_[k] = true end
			end
		end
		X._known = set_
		return set_
	end

	------------------------------------------------------------ lint 1 script
	-- opt: { known, blocked, compile }. Trả về { issues = { {sev, line, msg} }, facts = { urls, lines, bytes } }
	function X.lint(src, opt)
		local issues = {}
		local facts = { urls = {}, lines = 1, bytes = #src }
		local function add(sev, line, msg) issues[#issues + 1] = { sev = sev, line = line, msg = msg } end
		local _, nl = src:gsub("\n", "")
		facts.lines = nl + 1

		local lx = X.lex(src)
		local K, V, L, n = lx.K, lx.V, lx.L, lx.n

		-- 1) cú pháp
		local ok, cerr = opt.compile(src)
		local errs, loops = X.structure(lx)
		if ok == false then
			local ln, msg = tostring(cerr):match("^.-:(%d+):%s*(.*)$")
			if ln then add("err", tonumber(ln), T("sh_syntax", msg)) else add("err", nil, T("sh_syntax", tostring(cerr))) end
		else
			if ok == nil then add("info", nil, T("sh_nocompiler")) end
			if ok == nil then
				for _, e in ipairs(lx.errs) do add("err", e[1], T(e[2])) end
				for _, e in ipairs(errs) do add("err", e[1], T(e[2], e[3], e[4], e[5])) end
			end
		end

		-- 2) vòng lặp vô hạn
		for _, lp in ipairs(loops) do add("warn", lp[1], T("sh_inf")) end

		-- 3) biến chưa khai báo
		local undef, assigned = X.names(lx, opt.known)
		local list = {}
		for name, u in pairs(undef) do list[#list + 1] = { name, u[1], u[2] } end
		table.sort(list, function(a, b) if a[2] ~= b[2] then return a[2] < b[2] end return a[1] < b[1] end)
		for idx, u in ipairs(list) do
			if idx > 12 then break end
			if EXECAPI[u[1]] then add("warn", u[2], T("sh_undef_exec", u[1]))
			elseif SERVICES[u[1]] then add("warn", u[2], T("sh_undef_svc", u[1], u[1], u[1]))
			else add("warn", u[2], T("sh_undef", u[1], u[3])) end
		end
		local gl = {}
		for name, line in pairs(assigned) do gl[#gl + 1] = { name, line } end
		table.sort(gl, function(a, b) return a[2] < b[2] end)
		for idx, g in ipairs(gl) do
			if idx > 3 then break end
			add("info", g[2], T("sh_glob", g[1]))
		end

		-- 4) quét token: dịch vụ bị chặn, mạng, URL, che giấu mã...
		local escCount, charCount, seenWait = 0, 0, false
		for i = 1, n do
			local k, v, l = K[i], V[i], L[i]
			if k == "s" then
				if opt.blocked[v] then
					for b = math.max(1, i - 3), i - 1 do
						if K[b] == "n" and (V[b] == "GetService" or V[b] == "FindService" or V[b] == "service") then
							add("err", l, T("sh_blocked", v))
							break
						end
					end
				end
				local low = v:lower()
				if low:find("discord.com/api/webhooks", 1, true) or low:find("discordapp.com/api/webhooks", 1, true) then add("warn", l, T("sh_webhook")) end
				if v:find("ROBLOSECURITY", 1, true) then add("err", l, T("sh_cookie")) end
				local _, e1 = v:gsub("\\%d%d?%d?", "")
				local _, e2 = v:gsub("\\x%x%x", "")
				escCount = escCount + e1 + e2
				if #v > 300 and v:match("^[%w%+/=]+$") then add("warn", l, T("sh_obf", T("sh_obf_b64"))) end
				if v:match("^https?://") then
					local url = v
					local dynamic = (K[i + 1] == "o" and V[i + 1] == "..")
					local load = false
					for b = math.max(1, i - 8), i - 1 do
						if K[b] == "n" and (V[b] == "HttpGet" or V[b] == "HttpGetAsync" or V[b] == "loadstring") then load = true end
					end
					facts.urls[#facts.urls + 1] = { url = url, line = l, load = load and not dynamic, dynamic = dynamic }
				end
			elseif k == "n" then
				local pk, pv = K[i - 1], V[i - 1]
				local isField = pk == "o" and (pv == "." or pv == ":")
				if (v == "wait" or v == "spawn" or v == "delay") and not isField and K[i + 1] == "o" and V[i + 1] == "(" and not seenWait then
					seenWait = true
					add("info", l, T("sh_wait", v, v))
				end
				if (v == "HttpGet" or v == "HttpGetAsync") and K[i + 1] == "o" and V[i + 1] == "(" and K[i + 2] ~= "s" then
					add("info", l, T("sh_net_dyn"))
				end
				if v == "loadstring" and K[i + 1] == "o" and V[i + 1] == "(" and K[i + 2] ~= "s" then
					local isHttp = false
					for b = i + 2, math.min(n, i + 5) do if K[b] == "n" and (V[b] == "HttpGet" or V[b] == "HttpGetAsync") then isHttp = true end end
					if not isHttp then add("info", l, T("sh_dynload")) end
				end
				if v == "char" and pk == "o" and pv == "." and V[i - 2] == "string" then charCount = charCount + 1 end
				if isField and opt.blocked[v] and V[i - 2] == "game" then add("err", l, T("sh_blocked", v)) end
			end
		end
		if escCount >= 30 then add("warn", nil, T("sh_obf", T("sh_obf_esc"))) end
		if charCount >= 8 then add("warn", nil, T("sh_obf", T("sh_obf_char"))) end

		-- sắp xếp: theo dòng, rồi mức độ
		local rank = { err = 1, warn = 2, info = 3 }
		table.sort(issues, function(a, b)
			local la, lb = a.line or 0, b.line or 0
			if la ~= lb then return la < lb end
			return rank[a.sev] < rank[b.sev]
		end)
		return { issues = issues, facts = facts }
	end

	function X.analyze(src)
		return X.lint(src, { known = X.known(), blocked = BLOCKED, compile = X.rawCompile })
	end

	------------------------------------------------------------ Tab thông minh / tự thụt dòng
	local function colWidth(s, tw)
		local col = 0
		for c in s:gmatch(".") do
			if c == "\t" then col = col + tw - (col % tw) else col = col + 1 end
		end
		return col
	end
	local function endsWord(s, w)
		if s == w then return true end
		return s:sub(-#w) == w and not s:sub(-#w - 1, -#w - 1):match("[%w_]")
	end
	local function isOpener(trimmed)
		return endsWord(trimmed, "then") or endsWord(trimmed, "do") or endsWord(trimmed, "else") or endsWord(trimmed, "repeat")
			or trimmed:match("function%s*[%w_%.:]*%s*%b()%s*$") ~= nil or trimmed:match("[%{%(%[]$") ~= nil
	end
	local function stripComment(line)
		local c = line:gsub("%-%-.*$", "")
		return c:match("^%s*(.-)%s*$")
	end
	-- thụt dòng (theo cột) + nội dung của dòng không trống nằm ngay trên dòng bắt đầu ở vị trí lineStart
	local function lineAbove(t, lineStart, tw)
		local pos = lineStart - 1
		while pos >= 1 do
			local ls = t:sub(1, pos - 1):match(".*\n()") or 1
			local ln = t:sub(ls, pos - 1)
			if ln:match("%S") then return colWidth(ln:match("^[ \t]*"), tw), stripComment(ln) end
			pos = ls - 1
		end
		return nil
	end

	-- prev: văn bản trước, t: văn bản sau khi gõ, cp: CursorPosition (sau ký tự vừa gõ).
	-- Trả về văn bản mới + vị trí con trỏ mới, hoặc nil nếu không cần can thiệp.
	function X.smart(prev, t, cp, o)
		if not cp or cp < 2 or #t ~= #prev + 1 then return nil end
		local ins = cp - 1
		if prev ~= t:sub(1, ins - 1) .. t:sub(ins + 1) then return nil end
		local ch = t:sub(ins, ins)
		local tw = o.tab or 4
		local before = t:sub(1, ins - 1)
		local lineStart = before:match(".*\n()") or 1

		if ch == "\t" and o.smarttab then
			if o.shift then
				local nt0 = before .. t:sub(ins + 1)
				local ws = nt0:match("^[ \t]*", lineStart) or ""
				local removed
				if ws:sub(1, 1) == "\t" then removed = 1 else removed = math.min(#(ws:match("^ *") or ""), tw) end
				return nt0:sub(1, lineStart - 1) .. nt0:sub(lineStart + removed), math.max(lineStart, cp - 1 - removed)
			end
			local col = colWidth(t:sub(lineStart, ins - 1), tw)
			local spaces = tw - (col % tw)
			return before .. string.rep(" ", spaces) .. t:sub(ins + 1), ins + spaces
		end

		if ch == "\n" and o.autoind then
			local prevLine = t:sub(lineStart, ins - 1)
			local pws = prevLine:match("^[ \t]*") or ""
			local trimmed = stripComment(prevLine)
			local first = trimmed:match("^[%w_]+")
			local closer = first == "end" or first == "else" or first == "elseif" or first == "until" or trimmed:match("^[%}%)%]]") ~= nil
			local fixedWs = pws
			if closer then
				-- dòng vừa gõ xong là end/else/until/}: căn lại thụt dòng cho khớp khối đang đóng
				local pInd, pTrim = lineAbove(t, lineStart, tw)
				local cur = colWidth(pws, tw)
				if pInd and cur >= pInd then
					local target = isOpener(pTrim) and pInd or math.max(0, pInd - tw)
					fixedWs = string.rep(" ", target)
				end
			end
			local newWs = fixedWs
			if isOpener(trimmed) then newWs = newWs .. (newWs:find("\t", 1, true) and "\t" or string.rep(" ", tw)) end
			if fixedWs == pws and #newWs == 0 then return nil end
			local head = t:sub(1, lineStart - 1) .. fixedWs .. prevLine:sub(#pws + 1) .. "\n" .. newWs
			return head .. t:sub(ins + 1), #head + 1
		end
		return nil
	end
end

------------------------------------------------------------------ SCREENGUI
local screen = new("ScreenGui", {
	Name = "ScarletGUI", ResetOnSpawn = false, IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 999,
})

local function removeOld()
	local places = {}
	pcall(function() if gethui then table.insert(places, gethui()) end end)
	pcall(function() table.insert(places, game:GetService("CoreGui")) end)
	pcall(function() table.insert(places, Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")) end)
	for _, p in ipairs(places) do
		pcall(function()
			for _, nm in ipairs({ "ScarletGUI", "ScarletBlack" }) do
				local o = p:FindFirstChild(nm)
				if o then o:Destroy() end
			end
		end)
	end
end
removeOld()
local PARENT_USED = "?"
do
	local function tryParent(kind)
		local ok = pcall(function()
			if kind == "gethui" then
				if not gethui then error("no gethui") end
				screen.Parent = gethui()
			elseif kind == "coregui" then
				screen.Parent = game:GetService("CoreGui")
			else
				screen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui", 10)
			end
		end)
		if ok and screen.Parent then PARENT_USED = kind return true end
		pcall(function() screen.Parent = nil end)
		return false
	end
	local order = { "gethui", "coregui", "playergui" }
	if GUI_PARENT == "playergui" or GUI_PARENT == "coregui" or GUI_PARENT == "gethui" then order = { GUI_PARENT, "playergui" } end
	for _, k in ipairs(order) do
		if tryParent(k) then break end
	end
	if not screen.Parent then
		warn("[Scarlet] Không đặt được GUI vào đâu cả (gethui / CoreGui / PlayerGui đều lỗi)")
	end
end
do
	local t = 0
	while screen.AbsoluteSize.X <= 0 and t < 60 do task.wait(0.03) t = t + 1 end
end

local allConns = {}
local function track(c) table.insert(allConns, c) return c end
screen.Destroying:Connect(function()
	for _, c in ipairs(allConns) do pcall(function() c:Disconnect() end) end
end)

-- Cửa sổ chính
local gui = new("CanvasGroup", { Name = "Main", Visible = false, GroupTransparency = 1 }, screen)
bind(gui, "BackgroundColor3", "bg")
corner(gui, 14)
do
	local s = new("UIStroke", { Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, gui)
	bind(s, "Color", "border")
	bind(s, "Transparency", "borderT")
end

local bgMain = new("ImageLabel", { Name = "BgImage", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
	ScaleType = Enum.ScaleType.Crop, Visible = false }, gui)
local bar = new("Frame", { Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1, Active = true }, gui)
-- Nút "Edit" (Chỉnh sửa): chữ gợn sóng liên tục, vẽ bằng TextLabel nên không phụ thuộc asset
local penBtn = new("TextButton", { Name = "EditPen", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 8, 0.5, 0),
	Size = UDim2.fromOffset(50, 26), Text = "" }, bar)
corner(penBtn, 13)
bind(penBtn, "BackgroundColor3", "accent")
penBtn.BackgroundTransparency = 1
local penParts, penLetters = {}, {}
do
	local chars, widths, x = { "E", "d", "i", "t" }, { 10, 10, 6, 7 }, 8.5
	for idx, ch in ipairs(chars) do
		local l = new("TextLabel", { BackgroundTransparency = 1, Text = ch, Font = FONT_B, TextSize = 17,
			TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.fromOffset(widths[idx], 26),
			Position = UDim2.fromOffset(x, 0), Active = false }, penBtn)
		table.insert(penParts, { e = bind(l, "TextColor3", "mute"), key = "mute" })
		table.insert(penLetters, { l = l, x = x })
		x = x + widths[idx]
	end
end
do
	local t = textLabel(bar, "by " .. AUTHOR .. " " .. VERSION, "mute", 14, FONT_B)
	t.Name = "TitleText"
	t.Position = UDim2.fromOffset(66, 0)
	t.Size = UDim2.new(1, -80, 1, 0)
end

local body = new("Frame", { Position = UDim2.fromOffset(0, 34), Size = UDim2.new(1, 0, 1, -34), BackgroundTransparency = 1 }, gui)

local function makeScroll(pos, size)
	local s = new("ScrollingFrame", {
		Position = pos, Size = size, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y, ScrollBarThickness = 3,
	}, body)
	bindBg(s, "panelC", "panelT")
	bind(s, "ScrollBarImageColor3", "mute")
	new("UICorner", { CornerRadius = UDim.new(0, 0) }, s)   -- V7.2: bo góc khi dùng giao diện mới
	new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, s)
	new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8),
		PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, s)
	return s
end
local list = makeScroll(UDim2.new(0, 0, 0, SH), UDim2.new(0.28, 0, 1, -SH))
local sk = makeScroll(UDim2.new(0.28, 0, 0, 0), UDim2.new(0.72, 0, 1, 0))
local searchBox = new("TextBox", { Text = "", PlaceholderText = "", ClearTextOnFocus = false, Font = FONT, TextSize = 15,
	TextXAlignment = Enum.TextXAlignment.Left }, body)
new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }, searchBox)
corner(searchBox, 10)
stroke(searchBox)
bindBg(searchBox, "panel2C", "panel2T")
bind(searchBox, "TextColor3", "codeInk")
bind(searchBox, "PlaceholderColor3", "codeMute")

-- Logo
local logo = new("ImageButton", {
	Name = "Logo", Image = "", ScaleType = Enum.ScaleType.Crop, ZIndex = 10,
}, screen)
corner(logo, 1000)
bind(logo, "BackgroundColor3", "accent")   -- đổi theo Màu + Loop
local logoText = new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = "S",
	Font = FONT_B, TextScaled = true, ZIndex = 11 }, logo)
bind(logoText, "TextColor3", "on")
new("UIPadding", { PaddingTop = UDim.new(0.22, 0), PaddingBottom = UDim.new(0.22, 0) }, logoText)

-- Nhạc nền (nằm trong ScreenGui nên vẫn phát khi đóng GUI chính)
local sound = new("Sound", { Name = "ScarletMusic", Looped = true, Volume = 0.6 })
-- Sound đặt trong SoundService (đặt trong CoreGui/gethui đôi khi không phát); xoá bản cũ nếu chạy lại script
pcall(function()
	for _, o in ipairs(game:GetService("SoundService"):GetChildren()) do
		if o.Name == "ScarletMusic" then o:Destroy() end
	end
end)
do
	local okp = pcall(function() sound.Parent = game:GetService("SoundService") end)
	if not (okp and sound.Parent) then sound.Parent = screen end
	screen.Destroying:Connect(function() pcall(function() sound:Destroy() end) end)
end

------------------------------------------------------------------ VỊ TRÍ / KÍCH THƯỚC
local function clamp(v, a, b) return math.min(math.max(v, a), math.max(a, b)) end

local function placeLogo(x, y)
	local vp, w = screen.AbsoluteSize, logo.Size.X.Offset
	x, y = clamp(x, 4, vp.X - w - 4), clamp(y, 4, vp.Y - w - 4)
	logo.Position = UDim2.fromOffset(x, y)
	lpos = { x, y }
end
local guiW, guiH = 0, 0
local WIN_W = 210
local wins, winBg = {}, {}   -- cửa sổ rời + ảnh nền của chúng

-- Chấp nhận "123", "rbxassetid://123" hoặc link có ?id=123
local function assetUrl(s)
	s = tostring(s or ""):gsub("%s+", "")
	if s == "" then return "" end
	if s:match("^%d+$") then return "rbxassetid://" .. s end
	if s:find("^rbxassetid://") or s:find("^rbxasset://") or s:find("^rbxthumb://") then return s end
	local id = s:match("[?&]id=(%d+)") or s:match("(%d%d%d+)")
	if id then return "rbxassetid://" .. id end
	return ""
end

local function placeGui(x, y)
	local vp = screen.AbsoluteSize
	x, y = clamp(x, 0, vp.X - guiW), clamp(y, 0, vp.Y - guiH)
	gui.Position = UDim2.fromOffset(x, y)
	gpos = { x, y }
end
local function homeLogo()
	local vp, w = screen.AbsoluteSize, logo.Size.X.Offset
	placeLogo((vp.X - w) / 2, 12)
	logoHome = true
end
local function homeGui()
	local vp = screen.AbsoluteSize
	placeGui((vp.X - guiW) / 2, (vp.Y - guiH) / 2)
	guiHome = true
end

local function logoLook(animate)
	local tr = 1 - (open and set.lo or set.lo * 0.75)
	local col = open and W or C(150, 150, 150)
	local goal = { ImageTransparency = tr, BackgroundTransparency = tr, ImageColor3 = col }
	if animate then
		TweenService:Create(logo, TweenInfo.new(0.3), goal):Play()
	else
		for k, v in pairs(goal) do logo[k] = v end
	end
	if logoText then logoText.TextTransparency = tr end
end

local function applyBackground()
	local url = assetUrl(set.bgid)
	local tr = 1 - set.bgo
	local function fill(l)
		pcall(function()
			l.Image = url
			l.Visible = url ~= ""
			l.ImageTransparency = tr
		end)
	end
	fill(bgMain)
	for _, l in ipairs(winBg) do fill(l) end
end

local function applyMedia()
	local lu = assetUrl(set.logoid)
	logo.Image = lu
	logoText.Visible = (lu == "")
	pcall(function()
		sound.Volume = set.mvol
		sound.PlaybackSpeed = set.mspd
		sound.Looped = set.mloop
	end)
	applyBackground()
end

local function applyLayout()
	local lay = LAY()
	local l = lay.side == "l"
	local ins, bh = lay.inset or 0, lay.bh or 34
	bar.Size = UDim2.new(1, 0, 0, bh)
	body.Position = UDim2.fromOffset(0, bh)
	body.Size = UDim2.new(1, 0, 1, -bh)
	list.Position = UDim2.new(l and 0 or 1 - lay.w, l and ins or ins / 2, 0, SH)
	list.Size = UDim2.new(lay.w, -ins * 1.5, 1, -SH - ins)
	sk.Position = UDim2.new(l and lay.w or 0, l and ins / 2 or ins, 0, ins)
	sk.Size = UDim2.new(1 - lay.w, -ins * 1.5, 1, -2 * ins)
	searchBox.Position = UDim2.new(l and 0 or 1 - lay.w, 8 + (l and ins or ins / 2), 0, 4)
	searchBox.Size = UDim2.new(lay.w, -16 - ins * 1.5, 0, SH - 8)
	searchBox.PlaceholderText = T("search")
	searchBox.Font = lay.font or FONT
	local ul = list:FindFirstChildOfClass("UIListLayout")
	if ul then ul.Padding = UDim.new(0, lay.gap) end
	local vp = screen.AbsoluteSize
	local ls = math.clamp(vp.X * 0.09, 64, 96) * set.ls
	logo.Size = UDim2.fromOffset(ls, ls)
	-- Kích thước GUI: tỉ lệ theo màn hình (gs = 1 ≈ 85% vừa khung), kéo lên tới 120% sẽ phủ gần hết màn hình
	local fitW = math.min(vp.X * 0.96, vp.Y * 0.92 * 16 / 9)
	local w = math.clamp(math.min(fitW * 0.85, 960) * set.gs, 240, math.max(240, fitW))
	guiW, guiH = w, w * 9 / 16
	if (tonumber(set.gw) or 0) > 0 and (tonumber(set.gh) or 0) > 0 then   -- V7.1: kích thước do người dùng kéo
		guiW = math.clamp(set.gw, math.min(300, vp.X), math.max(300, vp.X))
		guiH = math.clamp(set.gh, math.min(200, vp.Y), math.max(200, vp.Y))
	end
	gui.Size = UDim2.fromOffset(guiW, guiH)
	if logoHome then homeLogo() elseif lpos then placeLogo(lpos[1], lpos[2]) end
	if guiHome then homeGui() elseif gpos then placeGui(gpos[1], gpos[2]) end
	gui.GroupTransparency = open and (1 - set.go) or 1
	logoLook(false)
	applyBackground()
	if RAD.X.skin then RAD.X.skin() end
end

-- Nhạc
local MTYPE = { [1] = "Image", [4] = "Mesh", [9] = "Place", [10] = "Model", [13] = "Decal", [24] = "Animation", [40] = "MeshPart", [62] = "Video" }

local function audioExt(u)
	local e = (u:lower():gsub("[?#].*$", "")):match("%.(%w+)$")
	if e == "ogg" or e == "wav" or e == "mp3" or e == "flac" then return e end
	return "mp3"
end

local function fetchBytes(url)
	local ok, data = pcall(function() return game:HttpGet(url) end)
	if ok and type(data) == "string" and #data > 0 then return data end
	local req
	pcall(function() req = request or http_request or (syn and syn.request) end)
	if type(req) == "function" then
		local ok2, res = pcall(req, { Url = url, Method = "GET" })
		if ok2 and type(res) == "table" and type(res.Body) == "string" and #res.Body > 0 and (res.StatusCode or 200) < 400 then
			return res.Body
		end
	end
	return nil
end

-- Tải nhạc: ID Roblox (kiểm tra loại asset, thử 2 kiểu link, báo lỗi rõ ràng) hoặc link .mp3 trực tiếp (executor)
local function loadMusic(play)
	MUS.token = MUS.token + 1
	local tk = MUS.token
	MUS.err, MUS.busy = nil, false
	pcall(function() sound:Stop() end)
	local raw = tostring(set.music or "")
	if raw == "" then
		pcall(function() sound.SoundId = "" end)
		return
	end
	MUS.busy = true
	task.spawn(function()
		local function alive() return tk == MUS.token end
		local function fail(msg)
			if alive() then MUS.err, MUS.busy = msg, false end
		end
		-- 1) link trực tiếp: tải về file rồi dùng getcustomasset
		if raw:lower():match("^https?://") and not raw:lower():find("roblox%.com") then
			local gca
			pcall(function() gca = getcustomasset or getsynasset end)
			if not (canFS and type(gca) == "function") then return fail(T("merr_url")) end
			local data = fetchBytes(raw)
			if not alive() then return end
			if not data then return fail(T("merr_dl")) end
			local file = "scarlet_music_" .. tostring(os.time()) .. "_" .. tk .. "." .. audioExt(raw)
			local ok, id = pcall(function() writefile(file, data) return gca(file) end)
			if not alive() then return end
			if not ok or not id then return fail(T("merr_url")) end
			pcall(function()
				sound.SoundId = id
				sound.TimePosition = 0
				if play then sound:Play() end
			end)
			MUS.busy = false
			return
		end
		-- 2) ID Roblox
		local url = assetUrl(raw)
		local id = url:match("(%d+)$") or url:match("id=(%d+)")
		if url == "" or not id then return fail(T("merr_load")) end
		local okInfo, info = pcall(function() return game:GetService("MarketplaceService"):GetProductInfo(tonumber(id)) end)
		if not alive() then return end
		if okInfo and type(info) == "table" and info.AssetTypeId and info.AssetTypeId ~= 3 then
			return fail(T("merr_type", MTYPE[info.AssetTypeId] or tostring(info.AssetTypeId)))
		end
		local tries = { "rbxassetid://" .. id, "https://www.roblox.com/asset/?id=" .. id }
		for _, u in ipairs(tries) do
			if not alive() then return end
			pcall(function()
				sound:Stop()
				sound.SoundId = u
				sound.TimePosition = 0
				if play then sound:Play() end
			end)
			local t0 = os.clock()
			while alive() and not sound.IsLoaded and os.clock() - t0 < 7 do task.wait(0.1) end
			if not alive() then return end
			if sound.IsLoaded then
				MUS.busy = false
				return
			end
		end
		fail(T("merr_load"))
	end)
end

local function togglePlay()
	if tostring(set.music or "") == "" then return end
	if sound.SoundId == "" or MUS.err then loadMusic(true) return end
	pcall(function()
		if sound.IsPlaying then sound:Pause()
		elseif sound.IsPaused then sound:Resume()
		else sound:Play() end
	end)
end
local function seekMusic(d)
	pcall(function()
		sound.TimePosition = math.clamp(sound.TimePosition + d, 0, math.max(0, sound.TimeLength))
	end)
end

local function draggable(handle, getPos, setPos, onTap, onDone)
	local down, moved, sx, sy, ox, oy, trackInput = false, false, 0, 0, 0, 0, nil
	local conns = {}
	conns[1] = handle.InputBegan:Connect(function(i)
		if isPress(i) then
			down, moved = true, false
			sx, sy = i.Position.X, i.Position.Y
			ox, oy = getPos()
			trackInput = i
		end
	end)
	conns[2] = UIS.InputChanged:Connect(function(i)
		if not down then return end
		if i.UserInputType == Enum.UserInputType.MouseMovement or i == trackInput then
			local dx, dy = i.Position.X - sx, i.Position.Y - sy
			if not moved and math.sqrt(dx * dx + dy * dy) > 5 then moved = true end
			if moved then setPos(ox + dx, oy + dy) end
		end
	end)
	conns[3] = UIS.InputEnded:Connect(function(i)
		if not down then return end
		if i == trackInput or i.UserInputType == Enum.UserInputType.MouseButton1 then
			down = false
			if moved then
				if onDone then onDone() end
			elseif onTap then
				onTap()
			end
		end
	end)
	return { Disconnect = function() for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end end }
end

local function setOpen(o)
	open = o
	if o then
		gui.Visible = true
		gui.GroupTransparency = 1
	end
	TweenService:Create(gui, TweenInfo.new(0.3), { GroupTransparency = o and (1 - set.go) or 1 }):Play()
	if not o then
		task.delay(0.3, function() if not open then gui.Visible = false end end)
	end
	logoLook(true)
	if RAD.X.sync then RAD.X.sync() end
end

------------------------------------------------------------------ THEME
local function applyTheme()
	computePalette()
	applyAll()
end

local function tickLoop(t)
	local lp = LOOPS[set.loop]
	if not lp then return end
	local c
	if set.loop == "rainbow" then
		c = Color3.fromHSV((t / 6) % 1, 0.85, 0.85)
	else
		local a = (math.sin(t * math.pi * 2 / 2.4 - math.pi / 2) + 1) / 2
		c = lp.a:Lerp(lp.b, a)
	end
	P.accent, P.border = c, c
	for _, l in pairs(binds) do
		for _, e in ipairs(l) do
			if e.k == "accent" or e.k == "border" then applyB(e) end
		end
	end
end
track(RunService.RenderStepped:Connect(function()
	if set.loop ~= "" then tickLoop(os.clock()) end
end))
-- chữ Edit gợn sóng liên tục: mỗi chữ lệch pha một chút
track(RunService.RenderStepped:Connect(function()
	local t = os.clock() * 5
	for i, p in ipairs(penLetters) do
		p.l.Position = UDim2.fromOffset(p.x, math.sin(t - i * 0.85) * 3)
	end
end))

local function applyAllSettings()
	applyTheme()
	applyMedia()
	applyLayout()
end

------------------------------------------------------------------ WIDGET
local rconns = {}
local function rconn(sig, fn) table.insert(rconns, sig:Connect(fn)) end
local lastBox, settingHeading
local dots = {}
local renderList, renderSkills, renderWindows, refreshAll

local function heading(text)
	local l = textLabel(nil, text, "mute", 14, FONT_B)
	l.Size = UDim2.new(1, 0, 0, 22)
	return l
end
local function hint(text)
	local l = textLabel(nil, text, "mute", 14)
	l.Size = UDim2.new(1, 0, 0, 22)
	return l
end

local function note(text, h)
	local l = hint(text)
	l.Size = UDim2.new(1, 0, 0, h or 44)
	l.TextWrapped = true
	l.TextTruncate = Enum.TextTruncate.None
	l.TextYAlignment = Enum.TextYAlignment.Top
	return l
end
local function baseRow(height, isButton)
	local row = new(isButton and "TextButton" or "Frame", { Size = UDim2.new(1, 0, 0, height) })
	if isButton then row.Text = "" end
	corner(row, set.ui2 and 12 or 10)
	stroke(row)
	bindBg(row, "panel2C", "panel2T")
	return row
end

-- Chép chữ vào clipboard (cần executor có setclipboard / toclipboard)
local function copyText(s)
	local fn
	pcall(function() fn = setclipboard or toclipboard or set_clipboard end)
	if type(fn) ~= "function" then return false end
	return (pcall(fn, s))
end

-- Hàng "kho code": không có công tắc, bấm để copy. Biểu tượng copy = 2 ô vuông chồng lệch nhẹ
local function copyRow(text, getCode)
	local row = baseRow(36, true)
	local lb = textLabel(row, text, "ink", 16)
	lb.Position, lb.Size = UDim2.fromOffset(14, 0), UDim2.new(1, -56, 1, 0)
	local ic = new("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0),
		Size = UDim2.fromOffset(18, 18), BackgroundTransparency = 1, Active = false }, row)
	local parts = {}
	-- hai ô vuông bo góc đan xen nhau: ô sau chỉ có viền, ô trước (nằm trên) được tô kín
	local function sq(x, y, filled)
		local f = new("Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(13, 13),
			BackgroundTransparency = filled and 0 or 1, BorderSizePixel = 0, Active = false }, ic)
		corner(f, 3)
		local st = new("UIStroke", { Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, f)
		parts[#parts + 1] = bind(st, "Color", "mute")
		if filled then parts[#parts + 1] = bind(f, "BackgroundColor3", "mute") end
	end
	sq(0, 0, false)
	sq(5, 5, true)

	local busy = false
	row.MouseButton1Click:Connect(function()
		if os.clock() < suppressUntil or busy then return end
		busy = true
		local code = tostring(getCode() or "")
		local ok = code ~= "" and copyText(code)
		lb.Text = code == "" and T("win_empty") or (ok and T("copied") or T("copy_fail"))
		for _, e in ipairs(parts) do rebind(e, ok and "accent" or "mute") end
		task.delay(1.2, function()
			busy = false
			if lb.Parent then
				lb.Text = text
				for _, e in ipairs(parts) do rebind(e, "mute") end
			end
		end)
	end)
	return row
end

local function toggleRow(text, on, fn)
	local row = baseRow(36, true)
	local lb = textLabel(row, text, "ink", 16)
	lb.Position, lb.Size = UDim2.fromOffset(14, 0), UDim2.new(1, -70, 1, 0)
	local track_ = new("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.fromOffset(34, 18) }, row)
	corner(track_, 9)
	local knob = new("Frame", { Size = UDim2.fromOffset(14, 14), Position = UDim2.fromOffset(2, 2) }, track_)
	corner(knob, 7)
	local tb, kb = bind(track_, "BackgroundColor3", "off"), bind(knob, "BackgroundColor3", "knobOff")
	local function paint(instant)
		rebind(tb, on and "accent" or "off")
		rebind(kb, on and "on" or "knobOff")
		local pos = UDim2.fromOffset(on and 18 or 2, 2)
		if instant then knob.Position = pos
		else TweenService:Create(knob, TweenInfo.new(0.2), { Position = pos }):Play() end
	end
	paint(true)
	row.MouseButton1Click:Connect(function()
		if os.clock() < suppressUntil then return end
		on = not on
		paint(false)
		fn(on)
	end)
	return row
end

local function buttonRow(text, hintText, fn)
	local row = baseRow(36, true)
	local lb = textLabel(row, text, "ink", 16)
	lb.Position, lb.Size = UDim2.fromOffset(14, 0), UDim2.new(0.5, -14, 1, 0)
	if hintText then
		local h = textLabel(row, hintText, "mute", 14, FONT, Enum.TextXAlignment.Right)
		h.Position, h.Size = UDim2.new(0.5, 0, 0, 0), UDim2.new(0.5, -14, 1, 0)
	end
	row.MouseButton1Click:Connect(fn)
	return row
end

local function chipBar(opts, val, fn)
	local barF = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 })
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Wraps = true, Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder }, barF)
	for i, o in ipairs(opts) do
		local selected = (o[1] == val)
		local b = new("TextButton", { Size = UDim2.new(0, 0, 0, 26), AutomaticSize = Enum.AutomaticSize.X, Text = o[2],
			Font = FONT, TextSize = 15, LayoutOrder = i }, barF)
		new("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }, b)
		corner(b, 13)
		if selected then
			bind(b, "BackgroundColor3", "accent")
			b.BackgroundTransparency = 0
			bind(b, "TextColor3", "on")
		else
			bind(b, "BackgroundColor3", "accent")
			b.BackgroundTransparency = 1
			bind(b, "TextColor3", "ink")
			stroke(b)
		end
		b.MouseButton1Click:Connect(function() fn(o[1]) end)
	end
	return barF
end

local function radioGroup(key, opts, after)
	local rows = {}
	for _, o in ipairs(opts) do
		local row = baseRow(36, true)
		local circle = new("Frame", { Position = UDim2.fromOffset(14, 10), Size = UDim2.fromOffset(16, 16), BackgroundTransparency = 1 }, row)
		corner(circle, 8)
		local cs = new("UIStroke", { Thickness = 2 }, circle)
		local sb = bind(cs, "Color", "off")
		local dot = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(8, 8) }, circle)
		corner(dot, 4)
		bind(dot, "BackgroundColor3", "accent")
		local lb = textLabel(row, o[2], "ink", 16)
		lb.Position, lb.Size = UDim2.fromOffset(40, 0), UDim2.new(1, -90, 1, 0)
		if o[3] then
			local sw = new("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0),
				Size = UDim2.fromOffset(34, 18), BackgroundColor3 = W }, row)
			corner(sw, 9)
			new("UIGradient", { Color = o[3] }, sw)
			stroke(sw)
		end
		local function paint(checked)
			rebind(sb, checked and "accent" or "off")
			dot.Visible = checked
		end
		paint(set[key] == o[1])
		table.insert(rows, { row = row, paint = paint, val = o[1] })
		row.MouseButton1Click:Connect(function()
			set[key] = o[1]
			for _, r in ipairs(rows) do r.paint(r.val == o[1]) end
			applyAllSettings()
			save()
			if after then after() end
		end)
		put(sk, row)
	end
end

local function sliderRow(text, key, min, max, opts)
	opts = opts or {}
	local fmt = opts.fmt or function(v) return math.floor(v * 100 + 0.5) .. "%" end
	local after = opts.after or applyLayout
	local row = baseRow(56, false)
	local lb = textLabel(row, text, "ink", 16)
	lb.Position, lb.Size = UDim2.fromOffset(14, 6), UDim2.new(1, -100, 0, 20)
	local val = textLabel(row, "", "mute", 15, FONT, Enum.TextXAlignment.Right)
	val.AnchorPoint, val.Position, val.Size = Vector2.new(1, 0), UDim2.new(1, -14, 0, 6), UDim2.fromOffset(70, 20)
	local barF = new("Frame", { Position = UDim2.new(0, 14, 0, 40), Size = UDim2.new(1, -28, 0, 4) }, row)
	corner(barF, 2)
	bind(barF, "BackgroundColor3", "off")
	local fill = new("Frame", { Size = UDim2.fromScale(0, 1) }, barF)
	corner(fill, 2)
	bind(fill, "BackgroundColor3", "accent")
	local knob = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(14, 14) }, barF)
	corner(knob, 7)
	bind(knob, "BackgroundColor3", "accent")
	local hit = new("TextButton", { Text = "", BackgroundTransparency = 1, Position = UDim2.new(0, 8, 0, 28), Size = UDim2.new(1, -16, 0, 26) }, row)

	local function show()
		local a = (set[key] - min) / (max - min)
		fill.Size = UDim2.new(a, 0, 1, 0)
		knob.Position = UDim2.new(a, 0, 0.5, 0)
		val.Text = fmt(set[key])
	end
	show()
	local dragging = false
	local function setFrom(x)
		local a = math.clamp((x - barF.AbsolutePosition.X) / math.max(1, barF.AbsoluteSize.X), 0, 1)
		local v = math.floor((min + a * (max - min)) / 0.05 + 0.5) * 0.05
		set[key] = math.clamp(v, min, max)
		show()
		after()
		save()
	end
	hit.InputBegan:Connect(function(i)
		if isPress(i) then
			dragging = true
			sk.ScrollingEnabled = false
			setFrom(i.Position.X)
		end
	end)
	rconn(UIS.InputChanged, function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			setFrom(i.Position.X)
		end
	end)
	rconn(UIS.InputEnded, function(i)
		if dragging and isPress(i) then
			dragging = false
			sk.ScrollingEnabled = true
		end
	end)
	return row
end

-- Ô nhập ID (ảnh / nhạc): Enter hoặc "Áp dụng" để áp dụng, × để xoá
local function inputRow(key, ph, onApply)
	local row = new("Frame", { Size = UDim2.new(1, 0, 0, 36), BackgroundTransparency = 1 })
	local tb = new("TextBox", { Size = UDim2.new(1, -124, 1, 0), Text = tostring(set[key] or ""), PlaceholderText = ph,
		ClearTextOnFocus = false, Font = FONT, TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left }, row)
	new("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }, tb)
	corner(tb, 10)
	stroke(tb)
	bindBg(tb, "panel2C", "panel2T")
	bind(tb, "TextColor3", "codeInk")
	bind(tb, "PlaceholderColor3", "codeMute")
	local function commit()
		set[key] = tb.Text:gsub("%s+", "")
		onApply()
		save()
	end
	tb.FocusLost:Connect(commit)
	local function mini(text, x, w, fn)
		local b = new("TextButton", { Position = UDim2.new(1, x, 0, 5), Size = UDim2.fromOffset(w, 26), Text = text,
			Font = FONT, TextSize = 15, BackgroundTransparency = 1 }, row)
		corner(b, 13)
		stroke(b)
		bind(b, "TextColor3", "ink")
		b.MouseButton1Click:Connect(fn)
		return b
	end
	mini(T("apply"), -116, 70, commit)
	mini("×", -42, 42, function() tb.Text = "" commit() end)
	return row
end

-- Hàng nhiều nút bằng nhau
local function btnBar(defs)
	local f = new("Frame", { Size = UDim2.new(1, 0, 0, 36), BackgroundTransparency = 1 })
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, f)
	local n = #defs
	for i, d in ipairs(defs) do
		local b = new("TextButton", { Size = UDim2.new(1 / n, -6 * (n - 1) / n, 1, 0), Text = d[1], Font = FONT,
			TextSize = 16, LayoutOrder = i }, f)
		corner(b, 10)
		stroke(b)
		bindBg(b, "panel2C", "panel2T")
		bind(b, "TextColor3", "ink")
		b.MouseButton1Click:Connect(d[2])
	end
	return f
end

-- opts.floating: mục đang ở cửa sổ rời -> nút trái là "←" (đưa vào lại), ngược lại là tay cầm "≡" để kéo
local function textRow(val, ph, onChange, onDel, delOff, opts)
	opts = opts or {}
	local row = new("Frame", { Size = UDim2.new(1, 0, 0, 36), BackgroundTransparency = 1 })
	local hb = new("TextButton", { Position = UDim2.fromOffset(0, 5), Size = UDim2.fromOffset(32, 26),
		Text = opts.floating and "←" or "≡", Font = FONT_B, TextSize = 18, BackgroundTransparency = 1 }, row)
	corner(hb, 13)
	stroke(hb)
	bind(hb, "TextColor3", opts.floating and "accent" or "mute")
	if opts.floating and opts.onReturn then hb.MouseButton1Click:Connect(opts.onReturn) end

	local tb = new("TextBox", { Position = UDim2.fromOffset(38, 0), Size = UDim2.new(1, -98, 1, 0), Text = val,
		PlaceholderText = ph, ClearTextOnFocus = false, Font = FONT, TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left }, row)
	new("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }, tb)
	corner(tb, 10)
	stroke(tb)
	bindBg(tb, "panel2C", "panel2T")
	bind(tb, "TextColor3", "codeInk")
	bind(tb, "PlaceholderColor3", "codeMute")
	if opts.floating then tb.TextTransparency = 0.45 end
	tb:GetPropertyChangedSignal("Text"):Connect(function()
		local t = tb.Text
		local n = utf8.len(t)
		if n and n > 24 then
			tb.Text = t:sub(1, utf8.offset(t, 25) - 1)
			return
		end
		onChange(t)
	end)
	lastBox = tb

	local del = new("TextButton", { Position = UDim2.new(1, -52, 0, 5), Size = UDim2.fromOffset(52, 26), Text = "×",
		Font = FONT_B, TextSize = 17, BackgroundTransparency = 1 }, row)
	corner(del, 13)
	stroke(del)
	local bgE = bind(del, "BackgroundColor3", "ink")
	local fgE = bind(del, "TextColor3", "ink")
	if delOff then del.TextTransparency = 0.65 end
	local armed = false
	del.MouseButton1Click:Connect(function()
		if delOff then return end
		if armed then onDel() return end
		armed = true
		del.Text = T("del_confirm")
		del.BackgroundTransparency = 0
		rebind(fgE, "bg")
		task.delay(2.5, function()
			if armed and del.Parent then
				armed = false
				del.Text = "×"
				del.BackgroundTransparency = 1
				rebind(fgE, "ink")
			end
		end)
	end)
	return row, hb
end

local function hasOn(it)
	for _, k in ipairs(it.skills) do if k.on then return true end end
	return false
end
local function updateDot(it)
	local d = it and dots[it]
	if not d then return end
	d.BackgroundTransparency = hasOn(it) and 0 or 1
end

local function scrollBottom()
	task.defer(function()
		sk.CanvasPosition = Vector2.new(0, math.max(0, sk.AbsoluteCanvasSize.Y - sk.AbsoluteSize.Y))
	end)
end

local function indexOf(arr, v)
	for i, x in ipairs(arr) do if x == v then return i end end
	return nil
end

-- Đổi chỗ phần tử trong arr: rows[from] chèn vào trước rows[to] (to = #rows + 1 nghĩa là xuống cuối)
local function moveRef(arr, rows, from, to)
	local mv = rows[from] and rows[from].ref
	local fi = mv and indexOf(arr, mv)
	if not fi then return end
	local before = #arr + 1
	if rows[to] then before = indexOf(arr, rows[to].ref) or before end
	local v = table.remove(arr, fi)
	if before > fi then before = before - 1 end
	table.insert(arr, before, v)
end

-- Nhấn giữ rồi kéo để đổi vị trí (spec.onMove) hoặc kéo ra ngoài GUI (spec.onOut, nếu có)
local DRAG_HOLD = 0.35
local function attachDrag(handle, spec)
	handle.InputBegan:Connect(function(i)
		if not isPress(i) then return end
		local me = spec.rows[spec.pos] and spec.rows[spec.pos].o
		if not me then return end
		-- InputObject.Position không tính thanh top bar, còn ScreenGui (IgnoreGuiInset = true) thì có -> cộng bù
		local ins = GuiService:GetGuiInset()
		local sx, sy = ptr(i)
		local cx, cy = sx, sy
		local state = "wait"
		local conns = {}
		local ghost, orbText
		local lastRipple = 0
		local ox, oy, rw, rh = 0, 0, 0, 0
		local target, out = nil, false

		local function update()
			-- quả cầu bám theo con trỏ, giống logo (màu, độ mờ, ảnh) và xoay chậm
			ghost.Position = UDim2.fromOffset(cx, cy)
			ghost.Rotation = (os.clock() * 90) % 360
			ghost.BackgroundColor3 = P.accent
			if orbText then orbText.TextColor3 = P.on end
			-- gợn sóng dư ảnh: toả ra nhẹ từ chỗ quả cầu đang đứng, mờ dần rồi mất
			if os.clock() - lastRipple > 0.42 then
				lastRipple = os.clock()
				local d0 = ghost:GetAttribute("big") or ghost.Size.X.Offset   -- cỡ sau khi phóng to
				local rp = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(cx, cy),
					Size = UDim2.fromOffset(d0, d0), BackgroundColor3 = P.accent, BackgroundTransparency = 0.82, ZIndex = 59 }, screen)
				corner(rp, 1000)
				local rs = new("UIStroke", { Thickness = 2, Color = P.accent, Transparency = 0.45 }, rp)
				local ti = TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
				TweenService:Create(rp, ti, { Size = UDim2.fromOffset(d0 * 1.9, d0 * 1.9), BackgroundTransparency = 1 }):Play()
				TweenService:Create(rs, ti, { Transparency = 1 }):Play()
				task.delay(1.2, function() rp:Destroy() end)
			end
			local mid = cy
			local sc = spec.scroller
			if sc then
				local top = sc.AbsolutePosition.Y
				local bot = top + sc.AbsoluteSize.Y
				local maxY = math.max(0, sc.AbsoluteCanvasSize.Y - sc.AbsoluteSize.Y)
				if mid < top + 24 then
					sc.CanvasPosition = Vector2.new(0, math.max(0, sc.CanvasPosition.Y - 8))
				elseif mid > bot - 24 then
					sc.CanvasPosition = Vector2.new(0, math.min(maxY, sc.CanvasPosition.Y + 8))
				end
			end
			out = false
			if spec.onOut then
				local gp, gs = gui.AbsolutePosition, gui.AbsoluteSize
				out = cx < gp.X or cx > gp.X + gs.X or mid < gp.Y or mid > gp.Y + gs.Y
			end
			target = #spec.rows + 1
			for k, r in ipairs(spec.rows) do
				if r.o.Parent and mid < r.o.AbsolutePosition.Y + r.o.AbsoluteSize.Y / 2 then
					target = k
					break
				end
			end
		end

		local function startDrag()
			state = "drag"
			suppressUntil = os.clock() + 30
			if spec.scroller then spec.scroller.ScrollingEnabled = false end
			ox, oy = me.AbsolutePosition.X, me.AbsolutePosition.Y
			rw, rh = me.AbsoluteSize.X, me.AbsoluteSize.Y
			-- quả cầu nhỏ giống logo (theo Màu/Loop, độ mờ logo, ảnh logo trong Setting)
			local d = math.clamp(logo.Size.X.Offset * 0.55, 38, 58)
			local tr = math.clamp(0.3 + (1 - set.lo) * 0.4, 0, 0.85)   -- mờ hơn logo một chút
			ghost = new("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(d, d),
				Position = UDim2.fromOffset(cx, cy), BackgroundColor3 = P.accent, BackgroundTransparency = tr,
				Image = logo.Image, ImageTransparency = tr, ImageColor3 = W, ScaleType = Enum.ScaleType.Crop, ZIndex = 60 }, screen)
			ghost:SetAttribute("big", d * 2)
			corner(ghost, 1000)
			if logo.Image == "" then
				orbText = new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = "R",
					Font = FONT_B, TextScaled = true, TextColor3 = P.on, TextTransparency = tr, ZIndex = 61 }, ghost)
				new("UIPadding", { PaddingTop = UDim.new(0.22, 0), PaddingBottom = UDim.new(0.22, 0) }, orbText)
			end
			-- phóng to gấp đôi (giữ nguyên tâm vì AnchorPoint 0.5)
			TweenService:Create(ghost, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
				{ Size = UDim2.fromOffset(d * 2, d * 2) }):Play()
			update()
		end

		local function finish(drop)
			if state == "done" then return end
			local was = state
			state = "done"
			for _, c in ipairs(conns) do c:Disconnect() end
			if spec.scroller then spec.scroller.ScrollingEnabled = true end
			if was ~= "drag" then return end
			suppressUntil = os.clock() + 0.3
			local gx, gy = cx - WIN_W / 2, cy - 15   -- cửa sổ rời xuất hiện với thanh tiêu đề dưới con trỏ
			ghost:Destroy()
			if not drop then return end
			if out and spec.onOut then
				spec.onOut(gx, gy)
			elseif target and target ~= spec.pos and target ~= spec.pos + 1 then
				spec.onMove(spec.pos, target)
			end
		end

		conns[1] = UIS.InputChanged:Connect(function(i2)
			if state == "done" then return end
			if i2.UserInputType == Enum.UserInputType.MouseMovement or i2 == i then
				cx, cy = ptr(i2)
				if state == "wait" then
					local dx, dy = cx - sx, cy - sy
					if dx * dx + dy * dy > 100 then finish(false) end   -- đang cuộn / lướt, không phải nhấn giữ
				else
					update()
				end
			end
		end)
		conns[2] = UIS.InputEnded:Connect(function(i2)
			if i2 == i or (i.UserInputType == Enum.UserInputType.MouseButton1 and i2.UserInputType == Enum.UserInputType.MouseButton1) then
				finish(true)
			end
		end)
		conns[3] = RunService.RenderStepped:Connect(function()
			if state == "drag" then update() end
		end)
		task.delay(DRAG_HOLD, function()
			if state == "wait" then startDrag() end
		end)
	end)
end

-- Bật/tắt 1 skill (dùng chung cho GUI chính, cửa sổ rời, Off all)
local function setSkillOn(k, it, v)
	if k.vault then return true end
	k.on = v
	save()
	onSkillToggle(it.name, k.name, v)
	if v then
		local ok = startSkill(k, it.name)
		if not ok then
			k.on = false
			save()
			return false
		end
	else
		stopSkill(k)
	end
	return true
end

local function countRunning()
	local n = 0
	for _ in pairs(running) do n = n + 1 end
	return n
end

local function offAll()
	local n = 0
	for _, it in ipairs(items) do
		for _, k in ipairs(it.skills) do
			if k.on or running[k] then
				n = n + 1
				stopSkill(k)
				if k.on then
					k.on = false
					pcall(onSkillToggle, it.name, k.name, false)
				end
			end
		end
	end
	for k_ in pairs(running) do stopSkill(k_) end
	save()
	return n
end

-- Tách / đưa vào lại (ô hoặc skill)
local function detach(obj, x, y)
	local vp = screen.AbsoluteSize
	obj.detached = true
	obj.wx, obj.wy = clamp(x, 0, vp.X - WIN_W), clamp(y, 0, vp.Y - 80)
	refreshAll()
	save()
end
local function attachBack(obj)
	obj.detached = false
	obj.wx, obj.wy = nil, nil
	refreshAll()
	save()
end
local function normCur()
	if cur >= 1 and cur <= #items and items[cur].detached then
		cur = -1
		for i, it in ipairs(items) do
			if not it.detached then cur = i break end
		end
	end
end

------------------------------------------------------------------ PANEL
local function listButton(text, selected, onClick, hasDot)
	local lay = LAY()
	local b = new("TextButton", { Size = UDim2.new(1, 0, 0, lay.rh), Text = "" })
	corner(b, lay.rad)
	bind(b, "BackgroundColor3", "accent")
	b.BackgroundTransparency = selected and 0 or 1
	local lb = textLabel(b, text, selected and "on" or "ink", lay.ts, lay.font)
	lb.Position, lb.Size = UDim2.fromOffset(14, 0), UDim2.new(1, -34, 1, 0)
	local dot = new("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(7, 7) }, b)
	corner(dot, 4)
	bind(dot, "BackgroundColor3", selected and "on" or "accent")
	dot.BackgroundTransparency = hasDot and 0 or 1
	if not selected then
		b.MouseEnter:Connect(function() b.BackgroundTransparency = 0.9 end)
		b.MouseLeave:Connect(function() b.BackgroundTransparency = 1 end)
	end
	b.MouseButton1Click:Connect(function()
		if os.clock() < suppressUntil then return end
		onClick()
	end)
	return b, dot
end

-- Tô sáng nút cây bút khi đang ở chế độ Chỉnh sửa
local function updatePen()
	local sel = (cur == 0)
	penBtn.BackgroundTransparency = sel and 0 or 1
	for _, p in ipairs(penParts) do rebind(p.e, sel and "on" or p.key) end
end

function renderList()
	local prev = scope
	scope = "list"
	binds.list = {}
	clear(list)
	dots = {}
	local lay = LAY()
	local q = query
	local function match(x) return q == "" or tostring(x):lower():find(q, 1, true) ~= nil end
	local function go(i) cur = i renderList() renderSkills() end
	local function addInfo()
		if match(T("info")) then put(list, (listButton(T("info"), cur == -1, function() go(-1) end, false))) end
	end
	local function addSetting()
		if match(T("setting")) then
			put(list, (listButton(T("setting"), cur == #items + 1, function() go(#items + 1) end, false)))
		end
	end
	addInfo()
	local rows = {}

	local function itemHit(it, i)
		if match(it.name ~= "" and it.name or tostring(i)) then return true end
		for _, k in ipairs(it.skills) do if match(k.name) then return true end end
		return false
	end
	local function folderOf(it)
		if not set.foldermode or not it.folder then return nil end
		for _, f in ipairs(folders) do if f.id == it.folder then return f end end
		return nil
	end
	local function addItem(i, it, indent)
		local nm = it.name ~= "" and it.name or tostring(i)
		local bt, dot = listButton(nm, cur == i, function() go(i) end, hasOn(it))
		dots[it] = dot
		if indent then
			local w = new("Frame", { Size = UDim2.new(1, 0, 0, lay.rh), BackgroundTransparency = 1 })
			bt.Position, bt.Size = UDim2.fromOffset(14, 0), UDim2.new(1, -14, 1, 0)
			bt.Parent = w
			put(list, w)
		else
			put(list, bt)
		end
		table.insert(rows, { o = bt, ref = it })
		if q == "" then
			attachDrag(bt, { scroller = list, rows = rows, pos = #rows, label = nm,
				onMove = function(from, to)
					local cObj, eObj = items[cur], items[eitem]
					moveRef(items, rows, from, to)
					if cObj then cur = indexOf(items, cObj) or cur end
					if eObj then eitem = indexOf(items, eObj) or eitem end
					refreshAll()
					save()
				end })
		end
	end
	local function folderButton(f, fi, total, any)
		local b = new("TextButton", { Size = UDim2.new(1, 0, 0, lay.rh), Text = "" })
		corner(b, lay.rad)
		stroke(b)
		bindBg(b, "panel2C", "panel2T")
		local expanded = f.open or q ~= ""
		local nm = f.name ~= "" and f.name or T("folder_n", fi)
		local lb = textLabel(b, (expanded and "▼  " or "▶  ") .. nm .. "  (" .. total .. ")", "accent", lay.ts, lay.font or FONT_B)
		lb.Position, lb.Size = UDim2.fromOffset(12, 0), UDim2.new(1, -30, 1, 0)
		local dot = new("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(7, 7) }, b)
		corner(dot, 4)
		bind(dot, "BackgroundColor3", "accent")
		dot.BackgroundTransparency = any and 0 or 1
		b.MouseButton1Click:Connect(function()
			if os.clock() < suppressUntil then return end
			f.open = not f.open
			renderList()
			save()
		end)
		return b
	end

	-- ô chưa vào thư mục (hoặc khi tắt chế độ thư mục: tất cả ô theo thứ tự)
	for i, it in ipairs(items) do
		if not it.detached and not folderOf(it) and itemHit(it, i) then addItem(i, it, false) end
	end
	if set.foldermode then
		for fi, f in ipairs(folders) do
			local mem, total, any = {}, 0, false
			local nameHit = match(f.name ~= "" and f.name or T("folder_n", fi))
			for i, it in ipairs(items) do
				if not it.detached and it.folder == f.id then
					total = total + 1
					if hasOn(it) then any = true end
					if nameHit or itemHit(it, i) then mem[#mem + 1] = { i, it } end
				end
			end
			if q == "" or nameHit or #mem > 0 then
				put(list, folderButton(f, fi, total, any))
				if f.open or q ~= "" then
					for _, m_ in ipairs(mem) do addItem(m_[1], m_[2], true) end
				end
			end
		end
	end
	addSetting()
	scope = prev
	updatePen()
end

local function addRow(text, fn)
	local row = baseRow(36, true)
	local lb = textLabel(row, text, "ink", 16)
	lb.Position, lb.Size = UDim2.fromOffset(14, 0), UDim2.new(1, -28, 1, 0)
	row.MouseButton1Click:Connect(fn)
	return row
end

local function scriptEditor()
	local opts = {}
	for i, it in ipairs(items) do opts[i] = { i, it.name ~= "" and it.name or tostring(i) } end
	put(sk, chipBar(opts, eitem, function(v) eitem = v escr = 1 renderSkills() end))
	local it = items[eitem]
	if #it.skills == 0 then put(sk, hint(T("no_skill_item"))) return end
	if escr > #it.skills then escr = #it.skills end
	if escr < 1 then escr = 1 end
	local sopts = {}
	for j, k in ipairs(it.skills) do sopts[j] = { j, k.name ~= "" and k.name or ((k.vault and "Code " or "Skill ") .. j) } end
	put(sk, chipBar(sopts, escr, function(v) escr = v renderSkills() end))
	local k = it.skills[escr]

	local X = RAD.X
	local TextService = game:GetService("TextService")
	local fontFace = (set.mono ~= false) and (X.FONTS[set.monofont or "Code"] or Enum.Font.Code) or FONT
	local csize = math.clamp(math.floor((tonumber(set.csize) or 15) + 0.5), 10, 24)
	local showLn = set.lnum ~= false
	local savedText = tostring(k.code or "")

	-- đo chữ để căn cột số dòng
	local lineH, GW = csize + 2, 0
	do
		local ok, sz = pcall(function() return TextService:GetTextSize("A0", csize, fontFace, Vector2.new(100000, 100000)) end)
		if ok and sz then lineH = sz.Y end
		if showLn then
			local ok2, sz2 = pcall(function() return TextService:GetTextSize("0000", csize, fontFace, Vector2.new(100000, 100000)) end)
			GW = math.ceil((ok2 and sz2) and sz2.X or csize * 2.4) + 16
		end
	end

	-- hàng huy hiệu trạng thái
	local badgeRow = new("Frame", { Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1 })
	local pills = new("Frame", { Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1 }, badgeRow)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder,
		VerticalAlignment = Enum.VerticalAlignment.Center }, pills)
	local posLb = textLabel(badgeRow, "", "mute", 13, FONT, Enum.TextXAlignment.Right)
	posLb.Size = UDim2.new(1, 0, 1, 0)
	local function mkPill(order)
		local p = new("TextButton", { Size = UDim2.new(0, 0, 0, 22), AutomaticSize = Enum.AutomaticSize.X, Font = FONT_B, TextSize = 13,
			Text = "", LayoutOrder = order, Visible = false }, pills)
		new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }, p)
		corner(p, 11)
		return p
	end
	local pExec, pDirty, pSher = mkPill(1), mkPill(2), mkPill(3)
	pSher.MouseButton1Click:Connect(function() X.open() end)
	put(sk, badgeRow)

	-- khung soạn thảo: cột số dòng + TextBox tự giãn chiều cao
	local wrap = new("Frame", { Size = UDim2.new(1, 0, 0, 220), AutomaticSize = Enum.AutomaticSize.Y })
	corner(wrap, 10)
	stroke(wrap)
	bindBg(wrap, "panel2C", "panel2T")
	local gutter
	if showLn then
		gutter = new("TextLabel", { Size = UDim2.new(0, GW, 0, 220), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 0.88,
			Font = fontFace, TextSize = csize, TextXAlignment = Enum.TextXAlignment.Right, TextYAlignment = Enum.TextYAlignment.Top,
			RichText = true, Text = "1", TextWrapped = false, TextTruncate = Enum.TextTruncate.None, Active = false }, wrap)
		corner(gutter, 10)
		new("UIPadding", { PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8) }, gutter)
		bind(gutter, "BackgroundColor3", "mute")
		bind(gutter, "TextColor3", "codeMute")
	end
	local box = new("TextBox", {
		Position = UDim2.fromOffset(GW, 0), Size = UDim2.new(1, -GW, 0, 220), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
		Text = tostring(k.code or ""), PlaceholderText = T(k.vault and "vault_ph" or "lua_ph"),
		ClearTextOnFocus = false, MultiLine = true, TextWrapped = true, Font = fontFace, TextSize = csize,
		TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
	}, wrap)
	new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8) }, box)
	box.TextTransparency = 0
	bind(box, "TextColor3", "codeInk")
	bind(box, "PlaceholderColor3", "codeMute")
	put(sk, wrap)

	local status = hint("")
	status.Size = UDim2.new(1, 0, 0, 40)
	status.TextWrapped = true
	status.TextYAlignment = Enum.TextYAlignment.Top
	local function stat(t) status.Text = t end
	stat(T("chars", #box.Text, MAX_CODE))
	put(sk, status)

	-- số dòng (có tính cả dòng bị xuống hàng tự động)
	local cache, cacheW = {}, 0
	local function wrapWidth()
		local w = box.AbsoluteSize.X - 20
		return w < 40 and 40 or w
	end
	local function rowsFor(line, w)
		if line == "" then return 1 end
		local r = cache[line]
		if r then return r end
		local ok, sz = pcall(function() return TextService:GetTextSize(line, csize, fontFace, Vector2.new(w, 100000)) end)
		r = (ok and sz) and math.max(1, math.floor(sz.Y / lineH + 0.5)) or 1
		cache[line] = r
		return r
	end
	local function renderGutter()
		if not (gutter and gutter.Parent) then return end
		local w = wrapWidth()
		if w ~= cacheW then cache, cacheW = {}, w end
		local bad = X.badLines(k, box.Text)
		local parts, ln = {}, 0
		for line in (box.Text .. "\n"):gmatch("(.-)\n") do
			ln = ln + 1
			local label = tostring(ln)
			local sev = bad and bad[ln]
			if sev then label = '<font color="' .. (sev == "err" and "#FF5060" or "#F5A623") .. '"><b>' .. label .. "</b></font>" end
			parts[#parts + 1] = label
			for _ = 2, rowsFor(line, w) do parts[#parts + 1] = "" end
		end
		gutter.Text = table.concat(parts, "\n")
	end
	local gtoken = 0
	local function scheduleGutter(now)
		if now then renderGutter() return end
		gtoken = gtoken + 1
		local my = gtoken
		task.delay(0.05, function()
			if my == gtoken then renderGutter() end
		end)
	end
	local lastW = 0
	box:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if box.AbsoluteSize.X ~= lastW then
			lastW = box.AbsoluteSize.X
			scheduleGutter()
		end
	end)
	task.delay(0.05, renderGutter)

	-- huy hiệu + vị trí con trỏ
	local function mmss(s)
		s = math.floor(s)
		if s >= 3600 then return string.format("%d:%02d:%02d", math.floor(s / 3600), math.floor(s / 60) % 60, s % 60) end
		return string.format("%02d:%02d", math.floor(s / 60), s % 60)
	end
	local function paint()
		if not pExec.Parent then return end
		local txt, bg, fg
		if k.vault then txt, bg, fg = T("bd_vault"), C(70, 120, 210), W
		elseif lastErr[k] then txt, bg, fg = "● " .. T("bd_err"), C(222, 60, 75), W
		elseif running[k] then txt, bg, fg = "● " .. T("bd_run", mmss(os.clock() - (X.t0[k] or os.clock()))), C(28, 170, 96), W
		else txt, bg, fg = "○ " .. T("bd_stop"), P.off, P.ink end
		pExec.Text, pExec.BackgroundColor3, pExec.TextColor3, pExec.BackgroundTransparency, pExec.Visible = txt, bg, fg, 0, true
		local dirty = box.Text ~= savedText
		pDirty.Visible = dirty
		if dirty then
			pDirty.Text, pDirty.BackgroundColor3, pDirty.TextColor3, pDirty.BackgroundTransparency = "● " .. T("bd_dirty"), C(245, 166, 35), K, 0
		end
		local rs = X.res[k]
		if rs and not k.vault then
			local stale = rs.code ~= box.Text
			local body = (rs.err + rs.warn == 0) and T("bd_clean") or T("bd_counts", rs.err, rs.warn)
			pSher.Text = T("bd_sher", body) .. (stale and T("bd_stale") or "")
			if stale then pSher.BackgroundColor3, pSher.TextColor3 = P.off, P.ink
			elseif rs.err > 0 then pSher.BackgroundColor3, pSher.TextColor3 = C(222, 60, 75), W
			elseif rs.warn > 0 then pSher.BackgroundColor3, pSher.TextColor3 = C(245, 166, 35), K
			else pSher.BackgroundColor3, pSher.TextColor3 = C(28, 170, 96), W end
			pSher.BackgroundTransparency, pSher.Visible = 0, true
		else
			pSher.Visible = false
		end
	end
	local function updatePos()
		local txt = box.Text
		local total = select(2, txt:gsub("\n", "")) + 1
		local cp = box.CursorPosition
		if cp and cp > 0 then
			local b4 = txt:sub(1, cp - 1)
			local ln = select(2, b4:gsub("\n", "")) + 1
			local lastNL = b4:match(".*()\n") or 0
			local seg = b4:sub(lastNL + 1)
			posLb.Text = T("pos_line", ln, (utf8.len(seg) or #seg) + 1, total)
		else
			posLb.Text = T("pos_total", total)
		end
	end
	local acc = 0
	rconn(RunService.Heartbeat, function(dt)
		acc = acc + dt
		if acc >= 0.5 then acc = 0 paint() end
	end)
	X.onRes = function()
		if box.Parent then paint() scheduleGutter(true) end
	end
	paint()
	updatePos()

	-- nhảy tới dòng từ bảng Sherlock
	if X.jump and X.jump.k == k then
		local jl = X.jump.line
		X.jump = nil
		task.delay(0.15, function()
			if not box.Parent then return end
			local text, pos, ln, rows = box.Text, 1, 1, 0
			local w = wrapWidth()
			while ln < jl do
				local nxt = text:find("\n", pos, true)
				if not nxt then break end
				rows = rows + rowsFor(text:sub(pos, nxt - 1), w)
				pos, ln = nxt + 1, ln + 1
			end
			pcall(function()
				local y = (wrap.AbsolutePosition.Y - sk.AbsolutePosition.Y + sk.CanvasPosition.Y) + 8 + rows * lineH - 60
				sk.CanvasPosition = Vector2.new(0, math.max(0, y))
			end)
			pcall(function()
				box:CaptureFocus()
				box.CursorPosition = pos
			end)
		end)
	end

	local prevText, busy = box.Text, false
	box:GetPropertyChangedSignal("Text"):Connect(function()
		if busy then return end
		local t = box.Text
		if #t > MAX_CODE then
			t = t:sub(1, MAX_CODE)
			while #t > 0 and not utf8.len(t) do t = t:sub(1, #t - 1) end
			box.Text = t
			return
		end
		if (set.smarttab ~= false or set.autoind ~= false) and box:IsFocused() then
			local shift = UIS:IsKeyDown(Enum.KeyCode.LeftShift) or UIS:IsKeyDown(Enum.KeyCode.RightShift)
			local nt, ncp = X.smart(prevText, t, box.CursorPosition, {
				tab = math.floor(tonumber(set.tabw) or 4), smarttab = set.smarttab ~= false, autoind = set.autoind ~= false, shift = shift })
			if nt and #nt <= MAX_CODE then
				busy = true
				prevText, t = nt, nt
				box.Text = nt
				pcall(function() box.CursorPosition = ncp end)
				busy = false
			end
		end
		prevText = t
		k.code = t
		stat(T("chars_typed", #t, MAX_CODE))
		updatePos()
		paint()
		scheduleGutter()
	end)
	box:GetPropertyChangedSignal("CursorPosition"):Connect(updatePos)
	box.FocusLost:Connect(function()
		k.code = box.Text
		save()
		updatePos()
	end)

	local function commit()
		k.code = box.Text
		savedText = box.Text
		save()
		paint()
	end
	local function fail(err)
		k.on = false
		updateDot(it)
		save()
		stat(T("err", tostring(err)))
		renderWindows()
	end

	if k.vault then
		-- Kho code: chỉ lưu + copy, không kiểm tra cú pháp, không chạy
		put(sk, buttonRow(T("save"), nil, function()
			commit()
			stat((set.autosave and canFS) and T("saved_ok") or T("saved_session"))
		end))
		put(sk, buttonRow(T("copy"), nil, function()
			commit()
			if box.Text == "" then stat(T("win_empty")) return end
			stat(copyText(box.Text) and T("copied") or T("copy_fail"))
		end))
		return
	end

	local function check()
		local c = box.Text
		if c:match("^%s*$") then return true end
		local fn, err = compile(c, "=check", {})
		if fn then return true end
		return false, err
	end
	put(sk, buttonRow(T("save"), T("save_hint"), function()
		commit()
		local ok, err = check()
		if not ok then
			if k.on then
				fail(err)
			else
				stat(T("saved_bad", tostring(err)))
			end
			return
		end
		if k.on then
			local ok2, err2 = startSkill(k, it.name)
			if ok2 then stat(T("saved_rerun")) else fail(err2) end
		elseif set.autosave and canFS then
			stat(T("saved_ok"))
		else
			stat(T("saved_session"))
		end
	end))
	put(sk, buttonRow(T("run"), T("run_hint"), function()
		commit()
		k.on = true
		local ok, err = startSkill(k, it.name)
		if ok then
			updateDot(it)
			save()
			onSkillToggle(it.name, k.name, true)
			stat(T("running_ok"))
			renderWindows()
		else
			fail(err)
		end
	end))
	put(sk, buttonRow(T("stop"), T("stop_hint"), function()
		stopSkill(k)
		k.on = false
		updateDot(it)
		save()
		onSkillToggle(it.name, k.name, false)
		stat(T("stopped"))
		renderWindows()
	end))
	local help = hint(T("help"))
	help.Size = UDim2.new(1, 0, 0, 60)
	help.TextWrapped = true
	help.TextTruncate = Enum.TextTruncate.None
	help.TextYAlignment = Enum.TextYAlignment.Top
	put(sk, help)
end

local GUIDE_ORDER = { "open", "skill", "edit", "script", "move", "float", "setting", "save", "vault", "note", "sherlock", "ui2" }
local function renderGuide()
	for _, g in ipairs(GUIDE_ORDER) do
		put(sk, heading(T("gh_" .. g)))
		local l = textLabel(nil, T("gb_" .. g), "ink", 15)
		l.Size = UDim2.new(1, 0, 0, 0)
		l.AutomaticSize = Enum.AutomaticSize.Y
		l.TextWrapped = true
		l.TextTruncate = Enum.TextTruncate.None
		l.TextYAlignment = Enum.TextYAlignment.Top
		put(sk, l)
	end
end

local function renderEditor()
	if eitem > #items then eitem = #items end
	if eitem < 1 then eitem = 1 end
	local chips = chipBar({ { "items", T("sub_items") }, { "skills", T("sub_skills") }, { "script", T("sub_script") }, { "guide", T("sub_guide") } }, esub,
		function(k) esub = k renderSkills() end)
	do   -- V7.1: nút Sherlock
		local shOn = RAD.X.shown
		local b = new("TextButton", { Size = UDim2.new(0, 0, 0, 26), AutomaticSize = Enum.AutomaticSize.X, Text = T("sher"), Font = FONT_B, TextSize = 15, LayoutOrder = 99 }, chips)
		new("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }, b)
		corner(b, 13)
		bind(b, "BackgroundColor3", "accent")
		b.BackgroundTransparency = shOn and 0 or 1
		bind(b, "TextColor3", shOn and "on" or "accent")
		if not shOn then stroke(b) end
		b.MouseButton1Click:Connect(function() RAD.X.toggle() end)
	end
	put(sk, chips)

	if esub == "items" then
		putSafe(sk, function()
			return addRow(T("add_item"), function()
				table.insert(items, { name = tostring(#items + 1), skills = {} })
				eitem = #items
				refreshAll()
				save()
				if lastBox then lastBox:CaptureFocus() end
				scrollBottom()
			end)
		end)
		if set.foldermode then
			putSafe(sk, function()
				return addRow(T("add_folder"), function()
					local mx = 0
					for _, f in ipairs(folders) do mx = math.max(mx, f.id) end
					table.insert(folders, { id = mx + 1, name = "", open = true })
					refreshAll()
					save()
					if lastBox then lastBox:CaptureFocus() end
					scrollBottom()
				end)
			end)
			put(sk, note(T("folder_hint"), 72))
			for fi, f in ipairs(folders) do
				putSafe(sk, function()
					local frow, fhb = textRow(f.name, T("ph_folder", fi),
						function(v) f.name = v renderList() save() end,
						function()
							for _, it_ in ipairs(items) do if it_.folder == f.id then it_.folder = nil end end
							table.remove(folders, indexOf(folders, f))
							refreshAll()
							save()
						end,
						false, {})
					fhb.Text = f.open and "▼" or "▶"
					fhb.TextSize = 14
					fhb.MouseButton1Click:Connect(function()
						f.open = not f.open
						fhb.Text = f.open and "▼" or "▶"
						renderList()
						save()
					end)
					return frow
				end)
			end
		end
		put(sk, note(T("drag_hint"), 58))
		local rows = {}
		for _, it in ipairs(items) do
			putSafe(sk, function()
				local row, hb = textRow(it.name, T("ph_item", indexOf(items, it) or 0),
					function(v) it.name = v renderList() renderWindows() save() end,
					function()
						for _, sk_ in ipairs(it.skills) do stopSkill(sk_) end
						table.remove(items, indexOf(items, it))
						if eitem > #items then eitem = #items end
						if cur > #items + 1 then cur = #items + 1 end
						refreshAll()
						save()
					end,
					#items < 2,
					{ floating = it.detached, onReturn = function() attachBack(it) end })
				if set.foldermode and #folders > 0 then
					local tbx = row:FindFirstChildOfClass("TextBox")
					if tbx then tbx.Size = UDim2.new(1, -156, 1, 0) end
					local fb = new("TextButton", { Position = UDim2.new(1, -112, 0, 5), Size = UDim2.fromOffset(52, 26), Text = "",
						Font = FONT, TextSize = 13, BackgroundTransparency = 1 }, row)
					corner(fb, 13)
					stroke(fb)
					bind(fb, "TextColor3", "accent")
					local function sn(t)
						local n_ = utf8.len(t) or #t
						if n_ > 4 then return t:sub(1, (utf8.offset(t, 5) or 5) - 1) .. "…" end
						return t
					end
					local function fname()
						for n_, f in ipairs(folders) do
							if f.id == it.folder then return sn(f.name ~= "" and f.name or ("#" .. n_)) end
						end
						return "—"
					end
					fb.Text = fname()
					fb.MouseButton1Click:Connect(function()
						local idx = 0
						for n_, f in ipairs(folders) do if f.id == it.folder then idx = n_ end end
						idx = idx + 1
						it.folder = folders[idx] and folders[idx].id or nil
						fb.Text = fname()
						renderList()
						save()
					end)
				end
				table.insert(rows, { o = row, ref = it })
				if not it.detached then
					attachDrag(hb, { scroller = sk, rows = rows, pos = #rows, label = it.name,
						onMove = function(from, to)
							local cObj, eObj = items[cur], items[eitem]
							moveRef(items, rows, from, to)
							if cObj then cur = indexOf(items, cObj) or cur end
							if eObj then eitem = indexOf(items, eObj) or eitem end
							refreshAll()
							save()
						end,
						onOut = function(x, y) detach(it, x, y) end })
				end
				return row
			end)
		end
		return
	end

	if esub == "script" then scriptEditor() return end
	if esub == "guide" then renderGuide() return end

	local opts = {}
	for i, it in ipairs(items) do opts[i] = { i, it.name ~= "" and it.name or tostring(i) } end
	put(sk, chipBar(opts, eitem, function(k) eitem = k renderSkills() end))
	local it = items[eitem]
	putSafe(sk, function()
		return addRow(T("add_skill"), function()
			table.insert(it.skills, { name = "Skill " .. (#it.skills + 1), on = false, code = "" })
			refreshAll()
			save()
			if lastBox then lastBox:CaptureFocus() end
			scrollBottom()
		end)
	end)
	putSafe(sk, function()
		return addRow(T("add_vault"), function()
			table.insert(it.skills, { name = "Code " .. (#it.skills + 1), on = false, code = "", vault = true })
			refreshAll()
			save()
			if lastBox then lastBox:CaptureFocus() end
			scrollBottom()
		end)
	end)
	put(sk, note(T("drag_hint"), 58))
	local rows = {}
	for _, k in ipairs(it.skills) do
		putSafe(sk, function()
			local row, hb = textRow(k.name, T(k.vault and "ph_vault" or "ph_skill", indexOf(it.skills, k) or 0),
				function(v) k.name = v renderWindows() save() end,
				function()
					stopSkill(k)
					table.remove(it.skills, indexOf(it.skills, k))
					refreshAll()
					save()
				end,
				false,
				{ floating = k.detached, onReturn = function() attachBack(k) end })
			table.insert(rows, { o = row, ref = k })
			if not k.detached then
				attachDrag(hb, { scroller = sk, rows = rows, pos = #rows, label = k.name,
					onMove = function(from, to)
						moveRef(it.skills, rows, from, to)
						refreshAll()
						save()
					end,
					onOut = function(x, y) detach(k, x, y) end })
			end
			return row
		end)
	end
	if #it.skills == 0 then put(sk, hint(T("no_skill_item"))) end
end

local function resetAll()
	for k_ in pairs(running) do stopSkill(k_) end
	if RAD.X.reset then RAD.X.reset() end
	items, set, folders = fresh(), copy(DEF), {}
	deleteSave()
	esub, eitem, sub, escr = "items", 1, "gen", 1
	cur = #items + 1
	pcall(function() sound:Stop() sound.SoundId = "" end)
	MUS.token, MUS.err, MUS.busy = MUS.token + 1, nil, false
	logoHome, guiHome = true, true
	applyAllSettings()
	homeLogo()
	homeGui()
	refreshAll()
	if settingHeading then settingHeading.Text = T("setting_reset") end
end

local function fmtTime(s)
	s = math.max(0, math.floor(s))
	return string.format("%d:%02d", math.floor(s / 60), s % 60)
end
local function musicStatus()
	if MUS.err then return MUS.err end
	if MUS.busy then return T("st_loading") end
	if sound.SoundId == "" then return T("st_none") end
	local st
	if sound.IsPlaying then st = T("st_playing")
	elseif sound.IsPaused then st = T("st_paused")
	else st = T("st_stopped") end
	return string.format("%s · %s / %s", st, fmtTime(sound.TimePosition), fmtTime(sound.TimeLength))
end

local function renderSetting()
	settingHeading = heading(T("setting"))
	put(sk, settingHeading)
	put(sk, chipBar({
		{ "gen", T("tab_gen") }, { "style", T("tab_style") }, { "ui", T("tab_ui") }, { "color", T("tab_color") }, { "loop", T("tab_loop") },
		{ "img", T("tab_img") }, { "music", T("tab_music") }, { "lang", T("tab_lang") }, { "off", T("tab_off") },
	}, sub, function(k) sub = k offMsg = nil renderSkills() end))

	if set.ui2 and (sub == "style" or sub == "ui" or sub == "color") then put(sk, note(T("ui2_note"), 62)) end

	if sub == "style" then
		local opts = {}
		for _, k in ipairs(STYLE_ORDER) do
			table.insert(opts, { k, T("st_" .. k), hard(STYLES[k].sw[1], STYLES[k].sw[2]) })
		end
		radioGroup("style", opts, function()
			if LAY().startEdit then cur = 0 end
			refreshAll()
		end)
	elseif sub == "ui" then
		radioGroup("theme", {
			{ "light", T("theme_light"), grad({ W, C(243, 236, 238) }) },
			{ "dark", T("theme_dark"), grad({ C(15, 11, 13), C(59, 50, 54) }) },
		})
	elseif sub == "color" then
		local opts = { { "", T("scheme_default") } }
		for _, k in ipairs(SCHEME_ORDER) do
			local o = SCHEMES[k]
			table.insert(opts, { k, T("sc_" .. k), hard(o.sw[1], o.sw[2]) })
		end
		radioGroup("scheme", opts)
	elseif sub == "loop" then
		local opts = { { "", T("loop_off") } }
		for _, k in ipairs(LOOP_ORDER) do
			table.insert(opts, { k, LOOPS[k].label, grad(LOOPS[k].colors) })
		end
		radioGroup("loop", opts)
	elseif sub == "lang" then
		radioGroup("lang", { { "vi", "Tiếng Việt" }, { "en", "English" } }, function() refreshAll() end)
	elseif sub == "img" then
		put(sk, heading(T("img_bg")))
		putSafe(sk, function() return inputRow("bgid", T("ph_img"), applyBackground) end)
		put(sk, heading(T("img_logo")))
		putSafe(sk, function() return inputRow("logoid", T("ph_img"), applyMedia) end)
		putSafe(sk, function() return sliderRow(T("sl_bgo"), "bgo", 0.1, 1) end)
		put(sk, note(T("img_note"), 44))
	elseif sub == "music" then
		put(sk, heading(T("music_id")))
		putSafe(sk, function() return inputRow("music", T("ph_music"), function() loadMusic(true) end) end)
		local tl = textLabel(nil, "", "mute", 15)
		tl.Size = UDim2.new(1, 0, 0, 22)
		tl.TextWrapped = true
		tl.TextTruncate = Enum.TextTruncate.None
		tl.AutomaticSize = Enum.AutomaticSize.Y
		tl.TextYAlignment = Enum.TextYAlignment.Top
		put(sk, tl)
		tl.Text = musicStatus()
		rconn(RunService.Heartbeat, function() tl.Text = musicStatus() end)
		putSafe(sk, function()
			return btnBar({
				{ T("play_pause"), togglePlay },
				{ T("stop"), function() pcall(function() sound:Stop() end) end },
			})
		end)
		putSafe(sk, function()
			return btnBar({
				{ T("seek_back"), function() seekMusic(-10) end },
				{ T("seek_fwd"), function() seekMusic(10) end },
			})
		end)
		putSafe(sk, function() return sliderRow(T("sl_vol"), "mvol", 0, 2, { after = applyMedia }) end)
		putSafe(sk, function()
			return sliderRow(T("sl_spd"), "mspd", 0.25, 3, {
				after = applyMedia,
				fmt = function(v) return string.format("%.2fx", v) end,
			})
		end)
		putSafe(sk, function()
			return toggleRow(T("loop_music"), set.mloop, function(v)
				set.mloop = v
				applyMedia()
				save()
			end)
		end)
	elseif sub == "off" then
		put(sk, hint(T("offall_running", countRunning())))
		putSafe(sk, function()
			return buttonRow(T("offall_btn"), T("offall_hint"), function()
				local n = offAll()
				offMsg = T("offall_done", n)
				refreshAll()
			end)
		end)
		if offMsg then put(sk, hint(offMsg)) end
	else
		putSafe(sk, function()
			return toggleRow(T("autosave"), set.autosave, function(v)
				set.autosave = v
				if v then save() else deleteSave() end
			end)
		end)
		putSafe(sk, function()
			return toggleRow(T("foldermode"), set.foldermode, function(v)
				set.foldermode = v
				save()
				refreshAll()
			end)
		end)
		putSafe(sk, function() return buttonRow(T("reset"), T("reset_hint"), resetAll) end)
		putSafe(sk, function() return sliderRow(T("sl_go"), "go", 0.3, 1) end)
		putSafe(sk, function() return sliderRow(T("sl_lo"), "lo", 0.2, 1) end)
		putSafe(sk, function() return sliderRow(T("sl_ls"), "ls", 0.6, 1.8) end)
		putSafe(sk, function() return sliderRow(T("sl_gs"), "gs", 0.5, 1.2, { after = function() set.gw, set.gh = 0, 0 applyLayout() end }) end)
		putSafe(sk, function()
			return sliderRow(T("sl_ry"), "rippleY", -1, 1, {
				fmt = function(v) return (math.floor(v * 100 + 0.5)) .. " px" end,
				after = function() end,
			})
		end)
		put(sk, heading(T("grp_editor")))
		putSafe(sk, function() return toggleRow(T("mono"), set.mono ~= false, function(v) set.mono = v save() end) end)
		put(sk, chipBar({ { "Code", "Code" }, { "RobotoMono", "Roboto Mono" }, { "Inconsolata", "Inconsolata" } }, set.monofont or "Code",
			function(v) set.monofont = v save() renderSkills() end))
		putSafe(sk, function()
			return sliderRow(T("sl_csize"), "csize", 11, 22, { fmt = function(v) return math.floor(v + 0.5) .. " px" end, after = function() end })
		end)
		putSafe(sk, function() return toggleRow(T("lnum"), set.lnum ~= false, function(v) set.lnum = v save() end) end)
		putSafe(sk, function() return toggleRow(T("smarttab"), set.smarttab ~= false, function(v) set.smarttab = v save() end) end)
		putSafe(sk, function() return toggleRow(T("autoind"), set.autoind ~= false, function(v) set.autoind = v save() end) end)
		put(sk, heading(T("tabw")))
		put(sk, chipBar({ { 2, T("tabw_n", 2) }, { 3, T("tabw_n", 3) }, { 4, T("tabw_n", 4) }, { 8, T("tabw_n", 8) } }, tonumber(set.tabw) or 4,
			function(v) set.tabw = v save() renderSkills() end))
		put(sk, note(T("smart_hint"), 66))
		put(sk, heading(T("grp_window")))
		putSafe(sk, function()
			return toggleRow(T("resize"), set.resize ~= false, function(v)
				set.resize = v
				save()
				if RAD.X.gripSync then RAD.X.gripSync() end
			end)
		end)
		putSafe(sk, function()
			return buttonRow(T("resize_reset"), (tonumber(set.gw) or 0) > 0 and (math.floor(guiW) .. "x" .. math.floor(guiH)) or T("resize_auto"), function()
				set.gw, set.gh = 0, 0
				applyLayout()
				save()
				renderSkills()
			end)
		end)
		put(sk, note(T("resize_hint"), 44))
	end
end

------------------------------------------------------------------ INFO
local function fmtHMS(sec)
	sec = math.max(0, math.floor(sec))
	return string.format("%d:%02d:%02d", math.floor(sec / 3600), math.floor(sec / 60) % 60, sec % 60)
end
local function getPing()
	local ms
	pcall(function() ms = game:GetService("Stats").Network.ServerStatsItem["Data Ping"]:GetValue() end)
	if not ms then pcall(function() ms = Players.LocalPlayer:GetNetworkPing() * 1000 end) end
	return ms
end
-- Roblox không cho client đọc vị trí server. Server Script (ServerCountry.server.lua) đặt Attribute "ServerCountry" để GUI đọc.
local CTRY = { text = nil, busy = false, tried = false }
local function execRequest(opts)
	local fn = request or http_request or (syn and syn.request) or (http and http.request) or (fluxus and fluxus.request)
	if type(fn) ~= "function" then return nil end
	local ok, res = pcall(fn, opts)
	if ok and type(res) == "table" then return res end
	return nil
end
local function hget(h, name)
	if type(h) ~= "table" then return nil end
	for k, v in pairs(h) do
		if tostring(k):lower() == name then return v end
	end
end
-- Dò nước của server (best-effort, cần executor có request và đăng nhập Roblox):
-- hỏi gamejoin để lấy IP máy chủ game, rồi tra IP bằng ip-api.
local function detectCountry()
	if CTRY.tried or CTRY.busy then return end
	CTRY.busy = true
	task.spawn(function()
		local ip
		pcall(function()
			if game.JobId == "" then return end
			local body = HttpService:JSONEncode({ placeId = game.PlaceId, isTeleport = false, gameId = game.JobId,
				gameJoinAttemptId = HttpService:GenerateGUID(false) })
			local headers = { ["Content-Type"] = "application/json", ["User-Agent"] = "Roblox/WinInet", Referer = "https://www.roblox.com/" }
			local opts = { Url = "https://gamejoin.roblox.com/v1/join-game-instance", Method = "POST", Headers = headers, Body = body }
			local r = execRequest(opts)
			if r and r.StatusCode == 403 then
				local tok = hget(r.Headers, "x-csrf-token")
				if tok then
					headers["X-CSRF-TOKEN"] = tok
					r = execRequest(opts)
				end
			end
			if r and r.Body then
				local d = HttpService:JSONDecode(r.Body)
				local js = d and d.joinScript
				if js then
					local ep = js.UdmuxEndpoints and js.UdmuxEndpoints[1]
					ip = (ep and ep.Address) or js.MachineAddress
				end
			end
		end)
		if ip then
			pcall(function()
				local r = execRequest({ Url = "http://ip-api.com/json/" .. ip .. "?fields=status,country,countryCode", Method = "GET" })
				if r and r.Body then
					local d = HttpService:JSONDecode(r.Body)
					if d and d.status == "success" then
						CTRY.text = d.country .. " (" .. d.countryCode .. ")"
					end
				end
			end)
		end
		CTRY.busy, CTRY.tried = false, true
	end)
end

-- Thứ tự: Attribute từ Server Script > SERVER_COUNTRY điền tay > tự dò bằng executor
local function getServerCountry()
	local v
	pcall(function() v = game:GetService("ReplicatedStorage"):GetAttribute("ServerCountry") end)
	if type(v) ~= "string" or v == "" then pcall(function() v = workspace:GetAttribute("ServerCountry") end) end
	if type(v) == "string" and v ~= "" then return v end
	if SERVER_COUNTRY ~= "" then return SERVER_COUNTRY end
	if CTRY.text then return CTRY.text end
	detectCountry()
	if CTRY.busy then return T("info_detecting") end
	return T("info_unknown")
end

local function renderInfo()
	put(sk, heading(T("info")))
	put(sk, note(T("info_intro"), 66))
	local vals = {}
	local function infoRow(label, value, key)
		local row = baseRow(36, false)
		local lb = textLabel(row, label, "ink", 16)
		lb.Position, lb.Size = UDim2.fromOffset(14, 0), UDim2.new(0.55, -14, 1, 0)
		local vl = textLabel(row, value, "mute", 16, FONT_B, Enum.TextXAlignment.Right)
		vl.Position, vl.Size = UDim2.new(0.55, 0, 0, 0), UDim2.new(0.45, -14, 1, 0)
		vals[key] = vl
		return row
	end
	putSafe(sk, function() return infoRow(T("info_author"), AUTHOR .. " · " .. VERSION, "author") end)
	putSafe(sk, function() return infoRow(T("info_srv_time"), "0:00:00", "srv") end)
	putSafe(sk, function() return infoRow(T("info_my_time"), "0:00:00", "me") end)
	putSafe(sk, function() return infoRow(T("info_fps"), "...", "fps") end)
	putSafe(sk, function() return infoRow(T("info_ping"), "...", "ping") end)
	putSafe(sk, function() return infoRow(T("info_country"), "...", "country") end)

	local function update(fps)
		pcall(function()
			vals.srv.Text = fmtHMS(workspace.DistributedGameTime)
			vals.me.Text = fmtHMS(time())
			if fps then vals.fps.Text = string.format("%d FPS", math.floor(fps + 0.5)) end
			local ms = getPing()
			vals.ping.Text = ms and string.format("%d ms", math.floor(ms + 0.5)) or "-"
			vals.country.Text = getServerCountry()
		end)
	end
	update(nil)
	local acc, frames = 0, 0
	rconn(RunService.Heartbeat, function(dt)
		if not open then return end
		acc, frames = acc + dt, frames + 1
		if acc >= 0.5 then
			local fps = frames / acc
			acc, frames = 0, 0
			update(fps)
		end
	end)
end

------------------------------------------------------------------ V7.1: SHERLOCK (bảng dò lỗi bên cạnh GUI)
;(function()   -- hàm riêng: tránh vượt giới hạn 200 biến local của hàm chính
	local X = RAD.X
	X.opts = { ext = true }
	X.res = setmetatable({}, { __mode = "k" })   -- kết quả quét theo từng skill (dùng cho huy hiệu + tô dòng lỗi)
	X.hashes = {}
	X.shown = false
	X.scanId = 0
	X.FONTS = {}
	for nm in ("Code RobotoMono Inconsolata"):gmatch("%S+") do
		local ok, f = pcall(function() return Enum.Font[nm] end)
		if ok and f then X.FONTS[nm] = f end
	end

	local SEV_HEX = { err = "#FF5060", warn = "#F5A623", info = "#5AA0F0" }
	local RANK = { err = 1, warn = 2, info = 3 }
	local MAX_EXT, MAX_EXT_BYTES = 10, 400000

	local function esc(s) return (tostring(s):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")) end
	local function hex(c)
		return string.format("#%02X%02X%02X", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
	end
	local function fmtBytes(n)
		if n < 1024 then return n .. " B" end
		return string.format("%.1f KB", n / 1024)
	end
	local function hostOf(u) return u:match("^%a+://([^/:?#]+)") or u end
	local function isPrivate(h)
		h = h:lower()
		if h == "localhost" or h:match("^127%.") or h:match("^10%.") or h:match("^192%.168%.") or h:match("^169%.254%.") or h:match("^0%.")
			or h:match("%.local$") or h:match("^%[") then return true end
		local a = h:match("^172%.(%d+)%.")
		return a ~= nil and tonumber(a) >= 16 and tonumber(a) <= 31
	end
	local SHORT = {}
	for w in ("bit.ly tinyurl.com t.co cutt.ly goo.gl rebrand.ly is.gd ow.ly shorturl.at tiny.cc"):gmatch("%S+") do SHORT[w] = true end

	function X.badLines(k, text)
		local rs = X.res[k]
		if not rs or rs.code ~= text then return nil end
		return rs.lines
	end

	local function labelOf(i, j, it, k)
		local a = (it.name ~= "" and it.name) or tostring(i)
		local b = (k.name ~= "" and k.name) or ("Skill " .. j)
		return a .. " › " .. b
	end

	local function targets(mode)
		local list, skipped = {}, 0
		if mode == "one" then
			local it = items[eitem]
			local k = it and it.skills[escr]
			if k then
				if k.vault then skipped = 1 else list[1] = { i = eitem, j = escr, it = it, k = k } end
			end
		else
			for i, it in ipairs(items) do
				for j, k in ipairs(it.skills) do
					if k.vault then skipped = skipped + 1 else list[#list + 1] = { i = i, j = j, it = it, k = k } end
				end
			end
		end
		return list, skipped
	end

	local function sortEntries(list)
		table.sort(list, function(a, b)
			local la, lb = a.line or 0, b.line or 0
			if la ~= lb then return la < lb end
			if a.sev ~= b.sev then return RANK[a.sev] < RANK[b.sev] end
			return tostring(a.msg) < tostring(b.msg)
		end)
	end

	------------------------------------------------------------ quét 1 đoạn code (và các script ngoài mà nó tải)
	local function scanSource(code, title, tg, depth, extUrl, ctx)
		local r = X.analyze(code)
		local h = (X.hash(code))
		local blk = {
			title = title, ext = extUrl, entries = {}, i = tg and tg.i, j = tg and tg.j,
			ref = (not extUrl and tg) and tg.k or nil,
			meta = T("sh_meta", r.facts.lines, fmtBytes(r.facts.bytes), h),
		}
		for _, is in ipairs(r.issues) do blk.entries[#blk.entries + 1] = is end
		local function add(sev, line, msg) blk.entries[#blk.entries + 1] = { sev = sev, line = line, msg = msg } end
		if not extUrl and tg and lastErr[tg.k] then add("err", nil, T("sh_runtime", tostring(lastErr[tg.k]))) end
		ctx.blocks[#ctx.blocks + 1] = blk

		for _, u in ipairs(r.facts.urls) do
			local host = hostOf(u.url)
			local show = #u.url > 70 and (u.url:sub(1, 67) .. "...") or u.url
			add("info", u.line, T("sh_net", show))
			if SHORT[host:lower()] then add("warn", u.line, T("sh_short", host)) end
			local branch = u.url:match("raw%.githubusercontent%.com/[^/]+/[^/]+/([^/]+)/")
			if branch and not (branch:match("^%x+$") and #branch >= 7) then add("info", u.line, T("sh_pin", branch)) end
			if u.dynamic then add("info", u.line, T("sh_net_dyn")) end
			if u.load and X.opts.ext then
				if ctx.seen[u.url] then
					-- đã dò rồi
				elseif depth >= 2 then
					add("info", u.line, T("sh_depth", show))
				elseif isPrivate(host) then
					add("info", u.line, T("sh_private", host))
				elseif ctx.fetched >= MAX_EXT then
					if not ctx.limitNoted then
						ctx.limitNoted = true
						add("info", u.line, T("sh_ext_limit", MAX_EXT))
					end
				else
					ctx.seen[u.url] = true
					ctx.fetched = ctx.fetched + 1
					local data = fetchBytes(u.url)
					if ctx.id ~= X.scanId then return blk end
					if not data then
						add("warn", u.line, T("sh_fetch_fail", host))
					elseif #data > MAX_EXT_BYTES then
						add("warn", u.line, T("sh_too_big", fmtBytes(#data)))
					else
						local dh = (X.hash(data))
						local old = X.hashes[u.url]
						if old and old ~= dh then add("warn", u.line, T("sh_changed", old, dh)) end
						X.hashes[u.url] = dh
						add("info", u.line, T("sh_ext_ok", host, fmtBytes(#data)))
						local path = u.url:match("^%a+://[^/]+(/.*)$") or ""
						if #path > 40 then path = "…" .. path:sub(-39) end
						scanSource(data, T("sh_ext_title", host .. path), tg, depth + 1, u.url, ctx)
						if ctx.id ~= X.scanId then return blk end
					end
				end
			end
		end
		sortEntries(blk.entries)
		return blk
	end

	function X.scan(mode)
		X.scanId = X.scanId + 1
		local id = X.scanId
		local list, skipped = targets(mode)
		if #list == 0 then
			X.rep = { blocks = {}, totals = { err = 0, warn = 0, info = 0, scripts = 0, ext = 0 }, none = true, skipped = skipped }
			X.state = nil
			X.render()
			return
		end
		X.state = "scanning"
		X.render()
		task.spawn(function()
			local ctx = { id = id, blocks = {}, seen = {}, fetched = 0, limitNoted = false }
			local locals = {}
			local ok, err = pcall(function()
				for _, tg in ipairs(list) do
					if id ~= X.scanId then return end
					local code = tostring(tg.k.code or "")
					if code:match("^%s*$") then
						local blk = { title = labelOf(tg.i, tg.j, tg.it, tg.k), meta = "", entries = { { sev = "info", msg = T("sh_empty") } } }
						ctx.blocks[#ctx.blocks + 1] = blk
						locals[#locals + 1] = { tg = tg, blk = blk, code = code }
					else
						local blk = scanSource(code, labelOf(tg.i, tg.j, tg.it, tg.k), tg, 0, nil, ctx)
						locals[#locals + 1] = { tg = tg, blk = blk, code = code }
					end
				end
			end)
			if id ~= X.scanId then return end
			local totals = { err = 0, warn = 0, info = 0, scripts = 0, ext = 0 }
			for _, b in ipairs(ctx.blocks) do
				if b.ext then totals.ext = totals.ext + 1 else totals.scripts = totals.scripts + 1 end
				for _, e in ipairs(b.entries) do totals[e.sev] = totals[e.sev] + 1 end
			end
			if not ok then
				ctx.blocks[#ctx.blocks + 1] = { title = "Sherlock", meta = "", entries = { { sev = "err", msg = tostring(err) } } }
				totals.err = totals.err + 1
			end
			for _, l in ipairs(locals) do
				local e, w, inf, lines = 0, 0, 0, {}
				for _, en in ipairs(l.blk.entries) do
					if en.sev == "err" then e = e + 1 elseif en.sev == "warn" then w = w + 1 else inf = inf + 1 end
					if en.line and (en.sev == "err" or en.sev == "warn") and lines[en.line] ~= "err" then lines[en.line] = en.sev end
				end
				X.res[l.tg.k] = { code = l.code, err = e, warn = w, info = inf, lines = lines, time = os.time() }
			end
			X.rep = { blocks = ctx.blocks, totals = totals, skipped = skipped, mode = mode, time = os.time() }
			X.state = nil
			X.render()
			if X.onRes then pcall(X.onRes) end
		end)
	end

	function X.jumpTo(blk, line)
		local k = blk.ref
		if not k then return end
		local fi, fj
		for i, it in ipairs(items) do
			for j, k2 in ipairs(it.skills) do
				if k2 == k then fi, fj = i, j end
			end
		end
		if not fi then return end
		cur, esub, eitem, escr = 0, "script", fi, fj
		X.jump = { k = k, line = line }
		renderList()
		renderSkills()
	end

	local function reportText()
		local rep = X.rep
		local out = { "Sherlock · Scarlet GUI " .. VERSION .. " · " .. os.date("%Y-%m-%d %H:%M:%S") }
		if not rep then return out[1] end
		local t = rep.totals
		out[#out + 1] = T("sh_done", t.scripts, t.ext, t.err, t.warn, t.info)
		for _, b in ipairs(rep.blocks) do
			out[#out + 1] = ""
			out[#out + 1] = "== " .. b.title .. (b.meta ~= "" and (" · " .. b.meta) or "")
			for _, e in ipairs(b.entries) do
				out[#out + 1] = "[" .. T("sh_sev_" .. e.sev) .. "]" .. (e.line and (" " .. T("sh_line", e.line)) or "") .. ": " .. tostring(e.msg)
			end
			if #b.entries == 0 then out[#out + 1] = T("sh_clean") end
		end
		return table.concat(out, "\n")
	end

	------------------------------------------------------------ giao diện bảng
	local panel, pl

	local function ensure()
		if panel then return end
		local prev = scope
		scope = "static"
		panel = new("Frame", { Name = "Sherlock", Visible = false, ZIndex = 5, Active = true, ClipsDescendants = true }, screen)
		bind(panel, "BackgroundColor3", "bg")
		panel.BackgroundTransparency = 0
		corner(panel, 14)
		local s = new("UIStroke", { Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, panel)
		bind(s, "Color", "border")
		bind(s, "Transparency", "borderT")
		local head = new("Frame", { Size = UDim2.new(1, 0, 0, 38), BackgroundTransparency = 1 }, panel)
		local ttl = textLabel(head, T("sher"), "accent", 18, FONT_B)
		ttl.Position, ttl.Size = UDim2.fromOffset(14, 0), UDim2.new(0, 90, 1, 0)
		local sub = textLabel(head, T("sher_sub"), "mute", 14)
		sub.Position, sub.Size = UDim2.fromOffset(104, 0), UDim2.new(1, -150, 1, 0)
		local x = new("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(30, 30),
			Text = "×", Font = FONT_B, TextSize = 24, BackgroundTransparency = 1 }, head)
		bind(x, "TextColor3", "mute")
		x.MouseButton1Click:Connect(function() X.close() end)
		pl = new("ScrollingFrame", { Position = UDim2.fromOffset(0, 38), Size = UDim2.new(1, 0, 1, -38), CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y, ScrollBarThickness = 3,
			BackgroundTransparency = 1 }, panel)
		bind(pl, "ScrollBarImageColor3", "mute")
		new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, pl)
		new("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 10), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, pl)
		scope = prev
	end

	function X.place()
		if not panel then return end
		local vp = screen.AbsoluteSize
		local gx, gy, gw, gh = gui.AbsolutePosition.X, gui.AbsolutePosition.Y, gui.AbsoluteSize.X, gui.AbsoluteSize.Y
		local pw = math.clamp(vp.X * 0.34, 240, 360)
		local x
		if gx + gw + 8 + pw <= vp.X then
			x = gx + gw + 8
		elseif gx - 8 - pw >= 0 then
			x = gx - 8 - pw
		else
			pw = math.max(220, gw * 0.62)
			x = gx + gw - pw
		end
		panel.Position = UDim2.fromOffset(x, gy)
		panel.Size = UDim2.fromOffset(pw, math.max(gh, 200))
	end

	function X.sync()
		if not panel then return end
		panel.Visible = X.shown and open and gui.Visible
	end

	local function entryRow(blk, e)
		local btn = new("TextButton", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Text = "" })
		corner(btn, 8)
		stroke(btn)
		bindBg(btn, "panel2C", "panel2T")
		local lb = textLabel(btn, "", "ink", 14)
		lb.Size = UDim2.new(1, 0, 0, 0)
		lb.AutomaticSize = Enum.AutomaticSize.Y
		lb.TextWrapped, lb.RichText, lb.Active = true, true, false
		lb.TextTruncate = Enum.TextTruncate.None
		lb.TextYAlignment = Enum.TextYAlignment.Top
		new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6) }, lb)
		local head = '<font color="' .. SEV_HEX[e.sev] .. '"><b>' .. T("sh_sev_" .. e.sev) .. "</b></font>"
		if e.line then head = head .. '  <font color="' .. hex(P.mute) .. '">' .. T("sh_line", e.line) .. "</font>" end
		lb.Text = head .. "\n" .. esc(e.msg)
		if e.line and blk.ref then
			btn.MouseButton1Click:Connect(function()
				if os.clock() < suppressUntil then return end
				X.jumpTo(blk, e.line)
			end)
		end
		return btn
	end

	local function blockHeader(blk)
		local lb = textLabel(nil, "", "ink", 15)
		lb.Size = UDim2.new(1, 0, 0, 0)
		lb.AutomaticSize = Enum.AutomaticSize.Y
		lb.TextWrapped, lb.RichText = true, true
		lb.TextTruncate = Enum.TextTruncate.None
		lb.TextYAlignment = Enum.TextYAlignment.Top
		local meta = blk.meta ~= "" and ('\n<font color="' .. hex(P.mute) .. '" size="13">' .. esc(blk.meta) .. "</font>") or ""
		lb.Text = "<b>" .. esc(blk.title) .. "</b>" .. meta
		return lb
	end

	function X.render()
		if not panel then return end
		local prev = scope
		scope = "sher"
		binds.sher = {}
		clear(pl)
		local rep = X.rep
		local msg
		if X.state == "scanning" then
			msg = T("sh_scanning")
		elseif rep and rep.none then
			msg = T("sh_none_target")
		elseif rep then
			local t = rep.totals
			msg = T("sh_done", t.scripts, t.ext, t.err, t.warn, t.info)
		else
			msg = T("sh_idle")
		end
		put(pl, note(msg, 40))
		put(pl, btnBar({
			{ T("sh_scan_one"), function() X.scan("one") end },
			{ T("sh_scan_all"), function() X.scan("all") end },
		}))
		put(pl, toggleRow(T("sh_ext"), X.opts.ext, function(v) X.opts.ext = v end))
		put(pl, note(T("sh_ext_hint"), 40))
		if rep and not rep.none and X.state ~= "scanning" then
			local t = rep.totals
			if t.err + t.warn + t.info == 0 then
				local ok = note(T("sh_clean"), 24)
				ok.TextColor3 = Color3.fromRGB(40, 190, 110)
				put(pl, ok)
			end
			for _, b in ipairs(rep.blocks) do
				put(pl, blockHeader(b))
				for _, e in ipairs(b.entries) do put(pl, entryRow(b, e)) end
			end
			put(pl, note(T("sh_tap_jump"), 40))
			put(pl, btnBar({
				{ T("sh_copy"), function() copyText(reportText()) end },
				{ T("sh_clear"), function() X.rep = nil X.render() end },
			}))
		end
		scope = prev
	end

	function X.open()
		ensure()
		X.shown = true
		X.place()
		X.sync()
		X.render()
		if not X.rep then X.scan("one") end
		if cur == 0 then renderSkills() end
	end

	function X.close()
		X.shown = false
		X.scanId = X.scanId + 1   -- huỷ lần quét đang chạy
		X.state = nil
		X.sync()
		if cur == 0 then renderSkills() end
	end

	function X.toggle()
		if X.shown then X.close() else X.open() end
	end

	function X.reset()
		X.scanId = X.scanId + 1
		X.rep, X.state, X.shown, X.hashes = nil, nil, false, {}
		X.res = setmetatable({}, { __mode = "k" })
		X.sync()
	end

	track(gui:GetPropertyChangedSignal("AbsolutePosition"):Connect(function() X.place() end))
	track(gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() X.place() end))
	track(screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() X.place() end))
end)()

local function buildSkills()
	if cur == -1 then
		renderInfo()
	elseif cur == 0 then
		put(sk, heading(T("edit_mode")))
		renderEditor()
	elseif cur == #items + 1 then
		renderSetting()
	else
		local ci = cur
		local it = items[ci]
		put(sk, heading(it.name ~= "" and it.name or T("item_n", ci)))
		local rows, shown = {}, 0
		local itemHit = qmatch(it.name ~= "" and it.name or ci)
		for _, k in ipairs(it.skills) do
			if not k.detached and (itemHit or qmatch(k.name)) then
				shown = shown + 1
				putSafe(sk, function()
					local nm = k.name ~= "" and k.name or T("unnamed")
					local row
					if k.vault then
						row = copyRow(nm, function() return k.code end)
					else
						row = toggleRow(nm, k.on, function(v)
							local ok = setSkillOn(k, it, v)
							updateDot(it)
							if not ok then task.defer(refreshAll) end
						end)
					end
					table.insert(rows, { o = row, ref = k })
					if query == "" then
						attachDrag(row, { scroller = sk, rows = rows, pos = #rows, label = nm,
							onMove = function(from, to)
								moveRef(it.skills, rows, from, to)
								refreshAll()
								save()
							end })
					end
					return row
				end)
				if lastErr[k] then
					local e = hint(T("err", lastErr[k]))
					e.Size = UDim2.new(1, 0, 0, 44)
					e.TextWrapped = true
					e.TextYAlignment = Enum.TextYAlignment.Top
					put(sk, e)
				end
			end
		end
		if shown == 0 then put(sk, hint(query ~= "" and T("no_result") or T("no_skill_view"))) end
	end
end

function renderSkills()
	for _, c in ipairs(rconns) do c:Disconnect() end
	rconns = {}
	local prev = scope
	scope = "skills"
	binds.skills = {}
	clear(sk)
	sk.ScrollingEnabled = true
	lastBox, settingHeading = nil, nil
	RAD.X.onRes = nil
	if cur < -1 or cur > #items + 1 then cur = -1 end
	local ok, err = pcall(buildSkills)
	if not ok then
		warn("[Scarlet] Render error: " .. tostring(err))
		putSafe(sk, function() error(err, 0) end)
	end
	scope = prev
end

------------------------------------------------------------------ CỬA SỔ RỜI
-- Ô / skill được kéo ra khỏi GUI chính: nằm trong ScreenGui riêng (không thuộc "gui"),
-- nên vẫn hiện khi GUI chính đóng và vẫn theo màu / loop / ảnh nền.
local function buildWindow(obj, it, isItem)
	local shown = {}
	if isItem then
		for _, k in ipairs(it.skills) do if not k.detached then shown[#shown + 1] = k end end
	else
		shown[1] = obj
	end
	local n = #shown
	local winW = isItem and WIN_W or 236   -- skill lẻ: cửa sổ gọn 1 hàng, không có tiêu đề như một ô
	local h = isItem and (30 + 8 + (n > 0 and n * 42 or 28)) or 44
	local vp = screen.AbsoluteSize
	local x = clamp(obj.wx or (30 + #wins * 24), 0, vp.X - winW)
	local y = clamp(obj.wy or (80 + #wins * 24), 0, vp.Y - h)

	local f = new("Frame", { Name = "Win", Size = UDim2.fromOffset(winW, h), Position = UDim2.fromOffset(x, y),
		BackgroundTransparency = 0.06, Active = true, ZIndex = 20 }, screen)
	bind(f, "BackgroundColor3", "bg")
	corner(f, 12)
	local s = new("UIStroke", { Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, f)
	bind(s, "Color", "border")
	bind(s, "Transparency", "borderT")
	local bgi = new("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
		ScaleType = Enum.ScaleType.Crop, Visible = false }, f)
	corner(bgi, 12)
	table.insert(winBg, bgi)

	local hdr
	if isItem then
		hdr = new("Frame", { Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1, Active = true }, f)
		local title = textLabel(hdr, obj.name ~= "" and obj.name or T("unnamed"), "ink", 16, FONT_B)
		title.Position, title.Size = UDim2.fromOffset(12, 0), UDim2.new(1, -52, 1, 0)
		local back = new("TextButton", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 3),
			Size = UDim2.fromOffset(30, 24), Text = "←", Font = FONT_B, TextSize = 18, BackgroundTransparency = 1 }, f)
		corner(back, 12)
		stroke(back)
		bind(back, "TextColor3", "accent")
		back.MouseButton1Click:Connect(function() attachBack(obj) end)

		local body_ = new("Frame", { Position = UDim2.fromOffset(6, 34), Size = UDim2.new(1, -12, 1, -40), BackgroundTransparency = 1 }, f)
		new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, body_)
		if n == 0 then
			local l = textLabel(body_, T("win_empty"), "mute", 14)
			l.Size = UDim2.new(1, 0, 0, 22)
		end
		for idx, k in ipairs(shown) do
			local nm_ = k.name ~= "" and k.name or T("unnamed")
			local row
			if k.vault then
				row = copyRow(nm_, function() return k.code end)
			else
				row = toggleRow(nm_, k.on, function(v)
					local ok = setSkillOn(k, it, v)
					updateDot(it)
					if not ok then task.defer(renderWindows) end
				end)
			end
			row.LayoutOrder = idx
			row.Parent = body_
		end

	else
		-- Skill lẻ: tay cầm kéo + công tắc + nút ← trên đúng 1 hàng
		hdr = new("TextButton", { Position = UDim2.fromOffset(5, 9), Size = UDim2.fromOffset(26, 26), Text = "≡",
			Font = FONT_B, TextSize = 18, BackgroundTransparency = 1 }, f)
		corner(hdr, 13)
		stroke(hdr)
		bind(hdr, "TextColor3", "mute")
		local nm_ = obj.name ~= "" and obj.name or T("unnamed")
		local row
		if obj.vault then
			row = copyRow(nm_, function() return obj.code end)
		else
			row = toggleRow(nm_, obj.on, function(v)
				local ok = setSkillOn(obj, it, v)
				updateDot(it)
				if not ok then task.defer(renderWindows) end
			end)
		end
		row.Position, row.Size = UDim2.fromOffset(36, 4), UDim2.new(1, -78, 0, 36)
		row.Parent = f
		local back = new("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0),
			Size = UDim2.fromOffset(30, 26), Text = "←", Font = FONT_B, TextSize = 18, BackgroundTransparency = 1 }, f)
		corner(back, 13)
		stroke(back)
		bind(back, "TextColor3", "accent")
		back.MouseButton1Click:Connect(function() attachBack(obj) end)
	end
	local cleanup = draggable(hdr,
		function() return f.Position.X.Offset, f.Position.Y.Offset end,
		function(nx, ny)
			local vp2 = screen.AbsoluteSize
			nx, ny = clamp(nx, 0, vp2.X - winW), clamp(ny, 0, vp2.Y - h)
			f.Position = UDim2.fromOffset(nx, ny)
			obj.wx, obj.wy = nx, ny
		end,
		nil,
		function()
			save()
			-- thả cửa sổ lên GUI chính đang mở = đưa vào lại
			if open then
				local gp, gs = gui.AbsolutePosition, gui.AbsoluteSize
				local cx, cy = f.AbsolutePosition.X + winW / 2, f.AbsolutePosition.Y + 15
				if cx > gp.X and cx < gp.X + gs.X and cy > gp.Y and cy < gp.Y + gs.Y then attachBack(obj) end
			end
		end)
	table.insert(wins, { frame = f, cleanup = function() cleanup:Disconnect() end })
end

function renderWindows()
	for _, w in ipairs(wins) do
		pcall(w.cleanup)
		w.frame:Destroy()
	end
	wins, winBg = {}, {}
	binds.win = {}
	local prev = scope
	scope = "win"
	for _, it in ipairs(items) do
		if it.detached then
			local ok, e = pcall(buildWindow, it, it, true)
			if not ok then warn("[Scarlet] Window error: " .. tostring(e)) end
		end
		for _, k in ipairs(it.skills) do
			if k.detached then
				local ok, e = pcall(buildWindow, k, it, false)
				if not ok then warn("[Scarlet] Window error: " .. tostring(e)) end
			end
		end
	end
	scope = prev
	applyBackground()
end

function refreshAll()
	normCur()
	renderList()
	renderSkills()
	renderWindows()
end

------------------------------------------------------------------ KHỞI TẠO
applyTheme()
do
	if not tostring(set.music or ""):lower():match("^https?://") then
		local u = assetUrl(set.music)
		if u ~= "" then sound.SoundId = u end
	end
end
applyMedia()
applyLayout()
if saved and saved.lpos then logoHome = false placeLogo(saved.lpos[1], saved.lpos[2]) else homeLogo() end
if saved and saved.gpos then guiHome = false placeGui(saved.gpos[1], saved.gpos[2]) else homeGui() end
track(screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
	if RAD.close then RAD.close(true) end
	applyLayout()
	renderWindows()
end))

track(draggable(logo,
	function() return logo.Position.X.Offset, logo.Position.Y.Offset end,
	function(x, y) logoHome = false placeLogo(x, y) end,
	function()
		if RAD.tap and RAD.tap() then return end
		setOpen(not open)
	end,
	save))
track(draggable(bar,
	function() return gui.Position.X.Offset, gui.Position.Y.Offset end,
	function(x, y) guiHome = false placeGui(x, y) end,
	nil,
	save))

track(penBtn.MouseButton1Click:Connect(function()
	if os.clock() < suppressUntil then return end
	cur = 0
	renderList()
	renderSkills()
end))
track(penBtn.MouseEnter:Connect(function() if cur ~= 0 then penBtn.BackgroundTransparency = 0.9 end end))
track(penBtn.MouseLeave:Connect(function() penBtn.BackgroundTransparency = (cur == 0) and 0 or 1 end))

track(UIS.InputBegan:Connect(function(i, processed)
	if not processed and i.KeyCode == TOGGLE_KEY then
		if RAD.close then RAD.close(true) end
		setOpen(not open)
	end
end))

------------------------------------------------------------------ V7.2: GIAO DIỆN MỚI (Aurora, Beta)
;(function()
	local X = RAD.X
	local wash = new("Frame", { Name = "Ui2Wash", Size = UDim2.fromScale(1, 1), BackgroundColor3 = W, BackgroundTransparency = 0, ZIndex = 0, Visible = false, Active = false }, gui)
	new("UIGradient", { Rotation = 115, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, C(70, 90, 190)), ColorSequenceKeypoint.new(0.55, C(120, 70, 200)), ColorSequenceKeypoint.new(1, C(200, 80, 150)) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.82), NumberSequenceKeypoint.new(1, 0.93) }) }, wash)
	local line = new("Frame", { Name = "Ui2Line", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 2),
		BackgroundColor3 = W, Visible = false, Active = false }, bar)
	new("UIGradient", { Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, C(124, 156, 255)), ColorSequenceKeypoint.new(0.5, C(196, 132, 255)),
		ColorSequenceKeypoint.new(1, C(255, 120, 170)) }) }, line)
	local tag = new("TextLabel", { Name = "Ui2Tag", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(46, 18),
		Text = "BETA", Font = FONT_B, TextSize = 11, Visible = false, Active = false }, bar)
	corner(tag, 9)
	bind(tag, "BackgroundColor3", "accent")
	bind(tag, "TextColor3", "on")
	X.skin = function()
		local lay, m = LAY(), set.ui2 == true
		wash.Visible, line.Visible, tag.Visible = m, m, m
		local gc = gui:FindFirstChildOfClass("UICorner")
		if gc then gc.CornerRadius = UDim.new(0, lay.gr or 14) end
		for _, f in ipairs({ list, sk }) do
			local c = f:FindFirstChildOfClass("UICorner")
			if c then c.CornerRadius = UDim.new(0, lay.card or 0) end
		end
		local t = bar:FindFirstChild("TitleText")
		if t then
			t.Text = m and ("Scarlet GUI  " .. VERSION) or ("by " .. AUTHOR .. " " .. VERSION)
			t.TextSize = m and 16 or 14
		end
	end
	X.skin()
end)()

------------------------------------------------------------------ V7.1: KÉO ĐỔI KÍCH THƯỚC
;(function()
	local X = RAD.X
	local grip = new("TextButton", { Name = "ResizeGrip", AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromScale(1, 1),
		Size = UDim2.fromOffset(32, 32), BackgroundTransparency = 1, Text = "", ZIndex = 60 }, gui)
	local h = new("Frame", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -7, 1, -7), Size = UDim2.fromOffset(12, 2), ZIndex = 61, Active = false }, grip)
	local v = new("Frame", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -7, 1, -7), Size = UDim2.fromOffset(2, 12), ZIndex = 61, Active = false }, grip)
	bind(h, "BackgroundColor3", "mute")
	bind(v, "BackgroundColor3", "mute")
	X.gripSync = function() grip.Visible = set.resize ~= false end
	X.gripSync()
	local down, moved, sx, sy, w0, h0, trackIn, lastTap = false, false, 0, 0, 0, 0, nil, 0
	track(grip.InputBegan:Connect(function(i)
		if not isPress(i) then return end
		down, moved, trackIn = true, false, i
		sx, sy, w0, h0 = i.Position.X, i.Position.Y, guiW, guiH
		if guiHome then
			guiHome = false
			gpos = { gui.Position.X.Offset, gui.Position.Y.Offset }
		end
	end))
	track(UIS.InputChanged:Connect(function(i)
		if not down or not (i.UserInputType == Enum.UserInputType.MouseMovement or i == trackIn) then return end
		local dx, dy = i.Position.X - sx, i.Position.Y - sy
		if not moved and math.abs(dx) + math.abs(dy) < 6 then return end
		moved = true
		local vp = screen.AbsoluteSize
		local nw = clamp(w0 + dx, math.min(300, vp.X), vp.X - gui.Position.X.Offset)
		local nh = clamp(h0 + dy, math.min(200, vp.Y), vp.Y - gui.Position.Y.Offset)
		set.gw, set.gh = nw, nh
		guiW, guiH = nw, nh
		gui.Size = UDim2.fromOffset(nw, nh)
	end))
	track(UIS.InputEnded:Connect(function(i)
		if not down then return end
		if i ~= trackIn and i.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
		down = false
		if moved then
			suppressUntil = os.clock() + 0.25
			save()
		else
			local now = os.clock()
			if now - lastTap < 0.4 then
				set.gw, set.gh = 0, 0
				lastTap = 0
				applyLayout()
				save()
			else
				lastTap = now
			end
		end
	end))
end)()

------------------------------------------------------------------ V7: SÓNG NƯỚC · MENU GIỮ LOGO
;(function()
	local function toScreen(i)
		local x, y = ptr(i)
		return x + RIPPLE_DX, y + RIPPLE_DY + (tonumber(set.rippleY) or 0) * 100
	end
	local function inside(o, x, y)
		if not (o and o.Parent) then return false end
		local p, sz = o.AbsolutePosition, o.AbsoluteSize
		return x >= p.X and x <= p.X + sz.X and y >= p.Y and y <= p.Y + sz.Y
	end

	-- Gợn sóng nước nhẹ: 2 vòng tròn toả ra rồi tan dần
	local function ripple(parent, x, y, size)
		if not (parent and parent.Parent) then return end
		for n = 1, 2 do
			task.delay((n - 1) * 0.13, function()
				if not (parent and parent.Parent) then return end
				local col = P.accent or W
				local r = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y),
					Size = UDim2.fromOffset(8, 8), BackgroundColor3 = col, BackgroundTransparency = 0.88,
					ZIndex = 90, Active = false }, parent)
				corner(r, 1000)
				local st = new("UIStroke", { Thickness = n == 1 and 1.6 or 1, Color = col, Transparency = 0.45 }, r)
				local d = size * (n == 1 and 1 or 0.68)
				local ti = TweenInfo.new(0.85, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
				TweenService:Create(r, ti, { Size = UDim2.fromOffset(d, d), BackgroundTransparency = 1 }):Play()
				TweenService:Create(st, ti, { Transparency = 1 }):Play()
				task.delay(0.9, function() r:Destroy() end)
			end)
		end
	end
	RAD.ripple = ripple

	track(UIS.InputBegan:Connect(function(i)
		if not isPress(i) then return end
		local x, y = toScreen(i)
		if open and gui.Visible and inside(gui, x, y) then
			ripple(gui, x - gui.AbsolutePosition.X, y - gui.AbsolutePosition.Y, math.clamp(guiW * 0.26, 80, 170))
		elseif inside(logo, x, y) then
			ripple(screen, logo.AbsolutePosition.X + logo.AbsoluteSize.X / 2, logo.AbsolutePosition.Y + logo.AbsoluteSize.Y / 2, logo.Size.X.Offset * 1.4)
		else
			for _, w in ipairs(wins) do
				if inside(w.frame, x, y) then ripple(screen, x, y, 90) break end
			end
		end
	end))

	---------------------------------------------------------------- Màn hình đen
	local blackGui
	local function blackOff()
		if blackGui then pcall(function() blackGui:Destroy() end) blackGui = nil end
	end
	local function blackOn()
		blackOff()
		local g = new("ScreenGui", { Name = "ScarletBlack", ResetOnSpawn = false, IgnoreGuiInset = true,
			ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 2000000000 })
		pcall(function() g.Parent = screen.Parent end)
		if not g.Parent then g.Parent = Players.LocalPlayer:WaitForChild("PlayerGui") end
		blackGui = g
		local f = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = K, BackgroundTransparency = 0,
			Active = true, ZIndex = 5 }, g)
		local hintL = new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(320, 30), BackgroundTransparency = 1, Text = T("black_hint"), Font = FONT,
			TextSize = 16, TextColor3 = C(150, 150, 150), TextTransparency = 0.55, ZIndex = 6 }, g)
		task.delay(2.2, function()
			if hintL.Parent then TweenService:Create(hintL, TweenInfo.new(0.8), { TextTransparency = 1 }):Play() end
		end)
		local last = 0
		f.InputBegan:Connect(function(i)
			if not isPress(i) then return end
			local t = os.clock()
			if t - last < 0.45 then blackOff() else last = t end
		end)
	end

	---------------------------------------------------------------- Camera: xa (góc 3) / gần (góc 1)
	local CAM = { mode = nil, orig = nil, conn = nil, fov = 15 }
	local function camRestore()
		if CAM.conn then CAM.conn:Disconnect() CAM.conn = nil end
		local o, p = CAM.orig, Players.LocalPlayer
		CAM.mode, CAM.orig = nil, nil
		if not o then return end
		pcall(function() p.CameraMode = o.mode end)
		pcall(function() p.CameraMinZoomDistance = o.minZ end)
		pcall(function() p.CameraMaxZoomDistance = o.maxZ end)
		pcall(function() workspace.CurrentCamera.FieldOfView = o.fov end)
	end
	local function camSet(mode)   -- bấm lại cùng chế độ = tắt
		local p = Players.LocalPlayer
		local was = CAM.mode
		camRestore()
		if was == mode then return end
		local cam = workspace.CurrentCamera
		CAM.orig = { mode = p.CameraMode, minZ = p.CameraMinZoomDistance, maxZ = p.CameraMaxZoomDistance,
			fov = cam and cam.FieldOfView or 70 }
		CAM.mode = mode
		if mode == "far" then
			pcall(function() p.CameraMode = Enum.CameraMode.Classic end)
			pcall(function() p.CameraMaxZoomDistance = 1200 end)
			pcall(function() p.CameraMinZoomDistance = 180 end)
		else
			CAM.fov = 15
			pcall(function() p.CameraMode = Enum.CameraMode.LockFirstPerson end)
		end
		CAM.conn = RunService.RenderStepped:Connect(function()
			local c = workspace.CurrentCamera
			if not c then return end
			if CAM.mode == "near" then
				if c.FieldOfView ~= CAM.fov then c.FieldOfView = CAM.fov end
			elseif CAM.mode == "far" and p.CameraMinZoomDistance < 180 then
				pcall(function() p.CameraMinZoomDistance = 180 end)
			end
		end)
	end
	-- lăn chuột khi đang zoom gần: chỉnh độ zoom
	track(UIS.InputChanged:Connect(function(i)
		if CAM.mode == "near" and i.UserInputType == Enum.UserInputType.MouseWheel then
			CAM.fov = math.clamp(CAM.fov - i.Position.Z * 2, 4, 60)
		end
	end))

	---------------------------------------------------------------- Menu hình tròn
	local MODES = {
		{ key = "center", cap = "rd_center" },
		{ key = "far", cap = "rd_far" },
		{ key = "near", cap = "rd_near" },
		{ key = "black", cap = "rd_black" },
		{ key = "ui2", cap = "rd_ui" },
		{ key = "kill", cap = "rd_kill" },
	}
	local circles, dismiss = {}, nil

	-- vị trí các hình tròn: ưu tiên kéo ra hai bên logo, hết chỗ thì xuống hàng dưới (hoặc lên nếu sát đáy)
	local function slots(cx, cy, lw, cs, n)
		local vp = screen.AbsoluteSize
		local sp, edge = cs + 10, cs / 2 + 6
		local out = {}
		local k = 0
		while #out < n do
			k = k + 1
			local off = lw / 2 + cs / 2 + 10 + (k - 1) * sp
			local added = false
			for _, sgn in ipairs({ 1, -1 }) do
				local x = cx + sgn * off
				if #out < n and x >= edge and x <= vp.X - edge then
					out[#out + 1] = { x, cy }
					added = true
				end
			end
			if not added then break end
		end
		local r = 0
		while #out < n do
			r = r + 1
			local vs = lw / 2 + cs / 2 + 12 + (r - 1) * sp
			local dirY = (cy + vs + edge > vp.Y) and -1 or 1
			local y = cy + dirY * vs
			local per = math.max(1, math.floor((vp.X - 2 * edge) / sp))
			local m = math.min(per, n - #out)
			for j = 1, m do
				out[#out + 1] = { math.clamp(cx + (j - (m + 1) / 2) * sp, edge, vp.X - edge), y }
			end
		end
		return out
	end

	local function closeRadial(instant)
		if not RAD.open then return end
		RAD.open = false
		local cx = logo.Position.X.Offset + logo.Size.X.Offset / 2
		local cy = logo.Position.Y.Offset + logo.Size.Y.Offset / 2
		local old = circles
		circles = {}
		if dismiss then dismiss:Destroy() dismiss = nil end
		for _, c in ipairs(old) do
			if instant then
				c:Destroy()
			else
				for _, ch in ipairs(c:GetChildren()) do
					if ch:IsA("TextLabel") then ch.Visible = false end
				end
				TweenService:Create(c, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.In),
					{ Size = UDim2.fromOffset(0, 0), Position = UDim2.fromOffset(cx, cy) }):Play()
				task.delay(0.26, function() c:Destroy() end)
			end
		end
	end
	RAD.close = closeRadial

	local function killAll()
		closeRadial(true)
		camRestore()
		blackOff()
		pcall(offAll)
		pcall(function() sound:Stop() end)
		for _, c in ipairs(rconns) do pcall(function() c:Disconnect() end) end
		pcall(function() sound:Destroy() end)
		pcall(function() screen:Destroy() end)
	end


	local confirmBox
	local function closeConfirm()
		if confirmBox then confirmBox:Destroy() confirmBox = nil end
	end
	-- Hộp thoại Có / Không: cùng kiểu với GUI chính (nền, viền, độ mờ, ảnh nền, màu theo Màu/Loop/Giao diện)
	local function confirmDestroy()
		closeConfirm()
		local prev = scope
		scope = "dlg"
		binds.dlg = {}
		local back = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = K, BackgroundTransparency = 0.45,
			Text = "", Active = true, ZIndex = 30 }, screen)
		confirmBox = back
		back.MouseButton1Click:Connect(closeConfirm)
		local bw = math.min(340, screen.AbsoluteSize.X - 24)
		local box = new("CanvasGroup", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(bw, 158), GroupTransparency = 1, Active = true }, back)
		bind(box, "BackgroundColor3", "bg")
		corner(box, 14)
		local bs = new("UIStroke", { Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, box)
		bind(bs, "Color", "border")
		bind(bs, "Transparency", "borderT")
		local url = assetUrl(set.bgid)
		if url ~= "" then
			new("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Crop,
				Image = url, ImageTransparency = 1 - set.bgo }, box)
		end
		local title = textLabel(box, T("rd_kill"), "accent", 18, FONT_B)
		title.Position, title.Size = UDim2.fromOffset(16, 12), UDim2.new(1, -32, 0, 24)
		local msg = textLabel(box, T("rd_confirm"), "ink", 15)
		msg.Position, msg.Size = UDim2.fromOffset(16, 40), UDim2.new(1, -32, 0, 52)
		msg.TextWrapped, msg.TextTruncate, msg.TextYAlignment = true, Enum.TextTruncate.None, Enum.TextYAlignment.Top
		local function btn(text, pos, primary, fn)
			local b = new("TextButton", { Position = pos, Size = UDim2.new(0.5, -22, 0, 38), Text = text, Font = FONT_B, TextSize = 16 }, box)
			corner(b, 10)
			stroke(b)
			if primary then
				bind(b, "BackgroundColor3", "accent")
				b.BackgroundTransparency = 0
				bind(b, "TextColor3", "on")
			else
				bindBg(b, "panel2C", "panel2T")
				bind(b, "TextColor3", "ink")
			end
			b.MouseButton1Click:Connect(fn)
		end
		btn(T("rd_yes"), UDim2.new(0, 16, 1, -52), true, function() killAll() end)
		btn(T("rd_no"), UDim2.new(0.5, 6, 1, -52), false, closeConfirm)
		TweenService:Create(box, TweenInfo.new(0.3), { GroupTransparency = 1 - set.go }):Play()
		scope = prev
	end

	local function toggleUI2()   -- V7.2: bật/tắt giao diện mới (giao diện cũ không bị xoá)
		set.ui2 = not set.ui2
		applyTheme()
		applyLayout()
		refreshAll()
		save()
		if not open then setOpen(true) end
	end

	local function openRadial()
		if RAD.open then closeRadial() return end
		if open then setOpen(false) end
		RAD.open = true
		local lw = logo.Size.X.Offset
		local cx, cy = logo.Position.X.Offset + lw / 2, logo.Position.Y.Offset + lw / 2
		local cs = math.clamp(lw * 0.78, 44, 70)
		local pos = slots(cx, cy, lw, cs, #MODES)
		dismiss = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 5,
			Active = true }, screen)
		dismiss.MouseButton1Click:Connect(function() closeRadial() end)
		for idx, md in ipairs(MODES) do
			local on = (CAM.mode == md.key) or (md.key == "ui2" and set.ui2 == true)
			local b = new("TextButton", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(cx, cy),
				Size = UDim2.fromOffset(0, 0), Text = "", ZIndex = 8, BackgroundColor3 = on and P.accent or P.bg,
				BackgroundTransparency = on and 0.05 or 0.12 }, screen)
			corner(b, 1000)
			new("UIStroke", { Thickness = 2, Color = P.accent, Transparency = 0.1 }, b)
			local fg = on and P.on or P.accent
			local ic
			if md.key == "black" then
				local dsk = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
					Size = UDim2.fromScale(0.44, 0.44), BackgroundColor3 = K, Active = false, ZIndex = 9 }, b)
				corner(dsk, 1000)
				new("UIStroke", { Thickness = 1.5, Color = W }, dsk)
			else
				local txt = ({ center = "+", far = "3", near = "1", ui2 = "UI", kill = "×" })[md.key]
				ic = new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = txt, Font = FONT_B,
					TextSize = math.floor(cs * 0.5), TextColor3 = fg, ZIndex = 9, Active = false }, b)
			end
			local cap = new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, 3),
				Size = UDim2.fromOffset(cs + 8, 42), BackgroundTransparency = 1, Text = T(md.cap), Font = FONT_B, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top,
				TextSize = 12, TextColor3 = W, TextTransparency = 1, TextStrokeColor3 = K, TextStrokeTransparency = 1,
				ZIndex = 9, Active = false }, b)
			table.insert(circles, b)

			TweenService:Create(b, TweenInfo.new(0.42, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, (idx - 1) * 0.05),
				{ Size = UDim2.fromOffset(cs, cs), Position = UDim2.fromOffset(pos[idx][1], pos[idx][2]) }):Play()
			TweenService:Create(cap, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, 0.3 + (idx - 1) * 0.05),
				{ TextTransparency = 0, TextStrokeTransparency = 0.35 }):Play()

			b.MouseButton1Click:Connect(function()
				ripple(screen, pos[idx][1], pos[idx][2], cs * 1.7)
				if md.key == "center" then
					closeRadial()
					guiHome = true
					homeGui()
					if not open then setOpen(true) end
					save()
				elseif md.key == "far" or md.key == "near" then
					camSet(md.key)
					closeRadial()
				elseif md.key == "ui2" then
					closeRadial()
					toggleUI2()
				elseif md.key == "black" then
					closeRadial(true)
					blackOn()
				elseif md.key == "kill" then
					closeRadial(true)
					confirmDestroy()
				end
			end)
		end
	end

	-- Giữ logo 1,5 giây (không kéo) -> tắt GUI và hiện menu hình tròn
	local HOLD_TIME = 1.5
	local holdFired, holdTok = false, 0
	track(logo.InputBegan:Connect(function(i)
		if not isPress(i) then return end
		holdFired = false
		holdTok = holdTok + 1
		local my = holdTok
		local sx, sy = i.Position.X, i.Position.Y
		local down, moved = true, false
		local c1, c2, ring
		local function done()
			down = false
			if c1 then c1:Disconnect() c1 = nil end
			if c2 then c2:Disconnect() c2 = nil end
			if ring then ring:Destroy() ring = nil end
		end
		c1 = UIS.InputChanged:Connect(function(i2)
			if i2.UserInputType == Enum.UserInputType.MouseMovement or i2 == i then
				local dx, dy = i2.Position.X - sx, i2.Position.Y - sy
				if dx * dx + dy * dy > 25 then
					moved = true
					done()   -- kéo logo = không tính là giữ
				end
			end
		end)
		c2 = UIS.InputEnded:Connect(function(i2)
			if i2 == i or (i.UserInputType == Enum.UserInputType.MouseButton1 and i2.UserInputType == Enum.UserInputType.MouseButton1) then
				done()
			end
		end)
		-- vòng sóng báo hiệu đang giữ (hiện sau 0.6 giây, to dần tới lúc kích hoạt)
		task.delay(0.3, function()
			if my ~= holdTok or not down or moved then return end
			local lw = logo.Size.X.Offset
			ring = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1,
				Position = UDim2.fromOffset(logo.Position.X.Offset + lw / 2, logo.Position.Y.Offset + lw / 2),
				Size = UDim2.fromOffset(lw, lw), ZIndex = 9, Active = false }, screen)
			corner(ring, 1000)
			local st = new("UIStroke", { Thickness = 2, Color = P.accent, Transparency = 0.7 }, ring)
			local ti = TweenInfo.new(HOLD_TIME - 0.3, Enum.EasingStyle.Linear)
			TweenService:Create(ring, ti, { Size = UDim2.fromOffset(lw * 1.7, lw * 1.7) }):Play()
			TweenService:Create(st, ti, { Transparency = 0.15 }):Play()
		end)
		task.delay(HOLD_TIME, function()
			if my == holdTok and down and not moved then
				done()
				holdFired = true
				openRadial()
			end
		end)
	end))

	RAD.tap = function()
		if holdFired then holdFired = false return true end
		if RAD.open then closeRadial() return true end
		if CAM.mode == "near" or CAM.mode == "far" then camRestore() return true end   -- đang zoom (góc 1 hoặc 3): chạm logo để tắt zoom
		return false
	end
end)()

-- Skill đã bật từ lần lưu trước thì chạy lại script
for _, it in ipairs(items) do
	for _, k in ipairs(it.skills) do
		if k.on and not startSkill(k, it.name) then k.on = false end
	end
end
refreshAll()
print("[Scarlet] " .. VERSION .. " đã tải · GUI nằm ở: " .. PARENT_USED .. " · bấm logo hoặc RightShift để mở")
track(searchBox:GetPropertyChangedSignal("Text"):Connect(function()
	query = searchBox.Text:lower()
	if query ~= "" and cur >= 1 and cur <= #items then
		local function hit(it)
			if it.detached then return false end
			if qmatch(it.name) then return true end
			for _, k in ipairs(it.skills) do if not k.detached and qmatch(k.name) then return true end end
			return false
		end
		if not hit(items[cur]) then
			for i, it in ipairs(items) do if hit(it) then cur = i break end end
		end
	end
	renderList()
	if cur >= 1 and cur <= #items then renderSkills() end
end))
