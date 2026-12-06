--[[
  Scarlet GUI  V7.0.0  -  Roblox (Luau)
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
local VERSION = "V7.0.0"
local SERVER_COUNTRY = ""                   -- tuỳ chọn: tự điền tên nước của server, vd "Singapore (SG)"
-- Trình biên dịch Lua. nil = dùng loadstring (executor / LoadStringEnabled).
-- Trong game thật, thay bằng hàm của Fiu/Rerubi: function(code, chunk, env) ... return fn end
local SCRIPT_COMPILER = nil
local FONT, FONT_B = Enum.Font.SourceSans, Enum.Font.SourceSansSemibold

-- Được gọi mỗi khi bật/tắt một skill
local function onSkillToggle(itemName, skillName, on)
	-- TODO: viết logic skill ở đây
	-- print(itemName, skillName, on)
end

------------------------------------------------------------------ DỮ LIỆU
local DEF = { autosave = false, go = 1, lo = 0.8, ls = 1, gs = 1, theme = "light", style = "basic", scheme = "", loop = "",
	lang = "vi", bgid = "", bgo = 0.6, logoid = LOGO_IMAGE, music = "", mvol = 0.6, mspd = 1, mloop = true, foldermode = false,
	shader = false, shon = true, shpreset = "" }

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
local SHADER = {}    -- chế độ Shader (logo chữ V), định nghĩa ở cuối file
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
		shader_mode = "Chế độ Shader", sh_title = "Shader", sh_on = "Bật shader", sh_presets = "Mẫu có sẵn", sh_adjust = "Tuỳ chỉnh",
		p_default = "Mặc định", p_morning = "Sáng sớm", p_noon = "Trưa", p_afternoon = "Chiều", p_evening = "Hoàng hôn", p_night = "Tối",
		p_midnight = "Nửa đêm", p_cinema = "Điện ảnh", p_vivid = "Rực rỡ",
		sh_clock = "Giờ trong game", sh_bright = "Độ sáng", sh_expo = "Phơi sáng", sh_sat = "Bão hoà màu", sh_con = "Tương phản",
		sh_bri = "Độ sáng màu", sh_bloom = "Bloom (loá sáng)", sh_bloomt = "Ngưỡng Bloom", sh_atm = "Khí quyển", sh_haze = "Sương mù",
		sh_rays = "Tia nắng", sh_blur = "Làm mờ", sh_diff = "Ánh sáng môi trường", sh_spec = "Phản chiếu môi trường",
		black_hint = "Chạm 2 lần để tắt",
		st_loading = "Đang tải…", merr_type = "ID này không phải âm thanh (loại: %s).",
		merr_load = "Không tải được nhạc: ID bị riêng tư / bị Roblox chặn hoặc không tồn tại. Hãy dùng ID nhạc công khai, nhạc do chính bạn tải lên, hoặc dán link .mp3 (cần executor).",
		merr_url = "Executor không hỗ trợ tải link (cần writefile + getcustomasset).", merr_dl = "Không tải được link này.",
		theme_light = "Sáng (Light)", theme_dark = "Tối (Dark)", scheme_default = "Mặc định (theo Sáng/Tối)",
		st_basic = "Basic", st_hacker = "Hacker", st_professional = "Professional", st_newbie = "Newbie", st_coder = "Coder", st_studio = "Scarlet Studio", st_instant = "Instant script",
		sc_bw = "Trắng đen", sc_wr = "Trắng đỏ", sc_rb = "Đỏ đen", sc_wb = "Đen trắng", loop_off = "Tắt",
		autosave = "Tự động lưu", reset = "Reset", reset_hint = "Đặt lại mặc định", setting_reset = "Setting · đã reset",
		sl_go = "Độ mờ GUI", sl_lo = "Độ mờ logo", sl_ls = "Độ to logo", sl_gs = "Độ to GUI", sl_bgo = "Độ hiện ảnh nền",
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
		shader_mode = "Shader mode", sh_title = "Shader", sh_on = "Enable shader", sh_presets = "Presets", sh_adjust = "Adjust",
		p_default = "Default", p_morning = "Morning", p_noon = "Noon", p_afternoon = "Afternoon", p_evening = "Sunset", p_night = "Night",
		p_midnight = "Midnight", p_cinema = "Cinematic", p_vivid = "Vivid",
		sh_clock = "Time of day", sh_bright = "Brightness", sh_expo = "Exposure", sh_sat = "Saturation", sh_con = "Contrast",
		sh_bri = "Color brightness", sh_bloom = "Bloom", sh_bloomt = "Bloom threshold", sh_atm = "Atmosphere", sh_haze = "Haze",
		sh_rays = "Sun rays", sh_blur = "Blur", sh_diff = "Ambient light", sh_spec = "Ambient reflection",
		black_hint = "Double-tap to turn off",
		st_loading = "Loading…", merr_type = "This ID is not audio (type: %s).",
		merr_load = "Could not load the music: the ID is private / blocked by Roblox or does not exist. Use a public audio ID, audio you uploaded yourself, or paste a .mp3 link (executor required).",
		merr_url = "This executor can't download links (needs writefile + getcustomasset).", merr_dl = "Could not download this link.",
		theme_light = "Light", theme_dark = "Dark", scheme_default = "Default (follows Light/Dark)",
		st_basic = "Basic", st_hacker = "Hacker", st_professional = "Professional", st_newbie = "Newbie", st_coder = "Coder", st_studio = "Scarlet Studio", st_instant = "Instant script",
		sc_bw = "White & black", sc_wr = "White & red", sc_rb = "Red & black", sc_wb = "Black & white", loop_off = "Off",
		autosave = "Auto save", reset = "Reset", reset_hint = "Restore defaults", setting_reset = "Settings · reset",
		sl_go = "GUI opacity", sl_lo = "Logo opacity", sl_ls = "Logo size", sl_gs = "GUI size", sl_bgo = "Background image opacity",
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
local function LAY() return STYLE_LAY[set.style] or STYLE_LAY.basic end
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
local binds = { static = {}, list = {}, skills = {}, win = {}, sh = {}, shui = {} }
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
do
	local ok = pcall(function()
		if not gethui then error("no gethui") end
		screen.Parent = gethui()
	end)
	if not (ok and screen.Parent) then
		ok = pcall(function() screen.Parent = game:GetService("CoreGui") end)
	end
	if not (ok and screen.Parent) then
		screen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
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
	if SHADER.layout then SHADER.layout() end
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
	list.Position = UDim2.new(l and 0 or 1 - lay.w, 0, 0, SH)
	list.Size = UDim2.new(lay.w, 0, 1, -SH)
	sk.Position = UDim2.new(l and lay.w or 0, 0, 0, 0)
	sk.Size = UDim2.new(1 - lay.w, 0, 1, 0)
	searchBox.Position = UDim2.new(l and 0 or 1 - lay.w, 8, 0, 4)
	searchBox.Size = UDim2.new(lay.w, -16, 0, SH - 8)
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
	gui.Size = UDim2.fromOffset(guiW, guiH)
	if logoHome then homeLogo() elseif lpos then placeLogo(lpos[1], lpos[2]) end
	if guiHome then homeGui() elseif gpos then placeGui(gpos[1], gpos[2]) end
	gui.GroupTransparency = open and (1 - set.go) or 1
	logoLook(false)
	if SHADER.layout then SHADER.layout() SHADER.look() end
	applyBackground()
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
	corner(row, 10)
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

	local box = new("TextBox", {
		Size = UDim2.new(1, 0, 0, 220), Text = tostring(k.code or ""), PlaceholderText = T(k.vault and "vault_ph" or "lua_ph"),
		ClearTextOnFocus = false, MultiLine = true, TextWrapped = true, Font = Enum.Font.Code, TextSize = 15,
		TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
	})
	new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10),
		PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8) }, box)
	corner(box, 10)
	stroke(box)
	bindBg(box, "panel2C", "panel2T")
	box.TextTransparency = 0
	bind(box, "TextColor3", "codeInk")
	bind(box, "PlaceholderColor3", "codeMute")
	put(sk, box)

	local status = hint("")
	status.Size = UDim2.new(1, 0, 0, 40)
	status.TextWrapped = true
	status.TextYAlignment = Enum.TextYAlignment.Top
	local function stat(t) status.Text = t end
	stat(T("chars", #box.Text, MAX_CODE))
	put(sk, status)

	box:GetPropertyChangedSignal("Text"):Connect(function()
		local t = box.Text
		if #t > MAX_CODE then
			t = t:sub(1, MAX_CODE)
			while #t > 0 and not utf8.len(t) do t = t:sub(1, #t - 1) end
			box.Text = t
			return
		end
		k.code = t
		stat(T("chars_typed", #t, MAX_CODE))
	end)
	box.FocusLost:Connect(function()
		k.code = box.Text
		save()
	end)

	local function commit()
		k.code = box.Text
		save()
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

local GUIDE_ORDER = { "open", "skill", "edit", "script", "move", "float", "setting", "save", "vault", "note" }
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
	put(sk, chipBar({ { "items", T("sub_items") }, { "skills", T("sub_skills") }, { "script", T("sub_script") }, { "guide", T("sub_guide") } }, esub,
		function(k) esub = k renderSkills() end))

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
	items, set, folders = fresh(), copy(DEF), {}
	deleteSave()
	esub, eitem, sub, escr = "items", 1, "gen", 1
	cur = #items + 1
	pcall(function() sound:Stop() sound.SoundId = "" end)
	MUS.token, MUS.err, MUS.busy = MUS.token + 1, nil, false
	logoHome, guiHome = true, true
	applyAllSettings()
	if SHADER.apply then SHADER.apply() end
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
		putSafe(sk, function()
			return toggleRow(T("shader_mode"), set.shader, function(v)
				set.shader = v
				if SHADER.apply then SHADER.apply() end
				save()
			end)
		end)
		putSafe(sk, function() return buttonRow(T("reset"), T("reset_hint"), resetAll) end)
		putSafe(sk, function() return sliderRow(T("sl_go"), "go", 0.3, 1) end)
		putSafe(sk, function() return sliderRow(T("sl_lo"), "lo", 0.2, 1) end)
		putSafe(sk, function() return sliderRow(T("sl_ls"), "ls", 0.6, 1.8) end)
		putSafe(sk, function() return sliderRow(T("sl_gs"), "gs", 0.5, 1.2) end)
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

------------------------------------------------------------------ V7: SÓNG NƯỚC · MENU GIỮ LOGO
do
	local function toScreen(i)
		return ptr(i)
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
			ripple(screen, x, y, logo.Size.X.Offset * 1.4)
		elseif SHADER.logo and SHADER.logo.Visible and inside(SHADER.logo, x, y) then
			ripple(screen, x, y, SHADER.logo.Size.X.Offset * 1.4)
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
			pcall(function() p.CameraMaxZoomDistance = 600 end)
			pcall(function() p.CameraMinZoomDistance = 90 end)
		else
			CAM.fov = 15
			pcall(function() p.CameraMode = Enum.CameraMode.LockFirstPerson end)
		end
		CAM.conn = RunService.RenderStepped:Connect(function()
			local c = workspace.CurrentCamera
			if not c then return end
			if CAM.mode == "near" then
				if c.FieldOfView ~= CAM.fov then c.FieldOfView = CAM.fov end
			elseif CAM.mode == "far" and p.CameraMinZoomDistance < 90 then
				pcall(function() p.CameraMinZoomDistance = 90 end)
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
		pcall(function() if SHADER.shutdown then SHADER.shutdown() end end)
		pcall(offAll)
		pcall(function() sound:Stop() end)
		for _, c in ipairs(rconns) do pcall(function() c:Disconnect() end) end
		pcall(function() sound:Destroy() end)
		pcall(function() screen:Destroy() end)
	end


	local confirmBox
	local function confirmDestroy()
		if confirmBox then confirmBox:Destroy() end
		local back = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = K, BackgroundTransparency = 0.45,
			Text = "", Active = true, ZIndex = 30 }, screen)
		confirmBox = back
		local box = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(290, 140), BackgroundColor3 = P.bg, ZIndex = 31, Active = true }, back)
		corner(box, 14)
		new("UIStroke", { Thickness = 2, Color = P.accent }, box)
		new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(14, 12), Size = UDim2.new(1, -28, 0, 60),
			Text = T("rd_confirm"), Font = FONT_B, TextSize = 17, TextWrapped = true, TextColor3 = P.ink or W, ZIndex = 32 }, box)
		local function btn(text, x, fill, fg, fn)
			local b = new("TextButton", { Position = UDim2.fromOffset(x, 88), Size = UDim2.fromOffset(122, 38), Text = text,
				Font = FONT_B, TextSize = 17, TextColor3 = fg, BackgroundColor3 = fill, ZIndex = 32 }, box)
			corner(b, 10)
			new("UIStroke", { Thickness = 1.5, Color = P.accent }, b)
			b.MouseButton1Click:Connect(fn)
		end
		btn(T("rd_yes"), 18, P.accent, P.on, function() killAll() end)
		btn(T("rd_no"), 150, P.bg, P.accent, function()
			if confirmBox then confirmBox:Destroy() confirmBox = nil end
		end)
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
			local on = (CAM.mode == md.key)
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
				local txt = ({ center = "+", far = "3", near = "1", kill = "×" })[md.key]
				ic = new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = txt, Font = FONT_B,
					TextSize = math.floor(cs * 0.5), TextColor3 = fg, ZIndex = 9, Active = false }, b)
			end
			local cap = new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, 3),
				Size = UDim2.fromOffset(cs * 2, 14), BackgroundTransparency = 1, Text = T(md.cap), Font = FONT_B,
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
		if CAM.mode == "near" then camRestore() return true end   -- zoom góc 1: chạm logo để hết zoom
		return false
	end
end


------------------------------------------------------------------ SHADER · LOGO CHỮ V
-- Bật "Chế độ Shader" ở Setting > Chung: hiện logo chữ V, bấm vào để mở bảng chỉnh shader.
-- Tắt chế độ: logo V biến mất, bảng đóng, ánh sáng của game được trả về như cũ.
do
	local Lighting = game:GetService("Lighting")
	local S = { on = false, fx = {}, panelOpen = false, ppos = nil, atm = nil, atmOrig = nil, atmCreated = false, orig = nil, conn = nil }
	SHADER.S = S

	-- { khoá, nhãn, min, max, bước, định dạng }
	local SL = {
		{ "clock", "sh_clock", 0, 24, 0.25, "%.2f" },
		{ "bright", "sh_bright", 0, 6, 0.1, "%.1f" },
		{ "expo", "sh_expo", -3, 3, 0.1, "%.1f" },
		{ "sat", "sh_sat", -1, 1, 0.05, "%.2f" },
		{ "con", "sh_con", -1, 1, 0.05, "%.2f" },
		{ "bri", "sh_bri", -0.5, 0.5, 0.05, "%.2f" },
		{ "bloomI", "sh_bloom", 0, 3, 0.1, "%.1f" },
		{ "bloomT", "sh_bloomt", 0, 4, 0.1, "%.1f" },
		{ "atmD", "sh_atm", 0, 1, 0.05, "%.2f" },
		{ "atmH", "sh_haze", 0, 10, 0.5, "%.1f" },
		{ "rays", "sh_rays", 0, 1, 0.05, "%.2f" },
		{ "blur", "sh_blur", 0, 40, 1, "%d" },
		{ "diff", "sh_diff", 0, 1, 0.05, "%.2f" },
		{ "spec", "sh_spec", 0, 1, 0.05, "%.2f" },
	}
	local FILL = { clock = 14, bright = 2, expo = 0, sat = 0, con = 0, bri = 0, bloomI = 0, bloomT = 2,
		atmD = 0, atmH = 0, rays = 0, blur = 0, diff = 1, spec = 1 }
	local PRE = {
		{ id = "default" },
		{ id = "morning", clock = 7, bright = 2.2, expo = 0.1, sat = 0.1, con = 0.05, bloomI = 0.5, bloomT = 1.8, atmD = 0.35, atmH = 2, rays = 0.1 },
		{ id = "noon", clock = 13, bright = 3, expo = 0, sat = 0.15, con = 0.1, bloomI = 0.35, bloomT = 2, atmD = 0.25, atmH = 0, rays = 0.08 },
		{ id = "afternoon", clock = 16.5, bright = 2.6, expo = 0.1, sat = 0.2, con = 0.1, bloomI = 0.6, bloomT = 1.6, atmD = 0.4, atmH = 2.5, rays = 0.15 },
		{ id = "evening", clock = 18.2, bright = 2, expo = 0.15, sat = 0.3, con = 0.15, bri = -0.02, bloomI = 0.8, bloomT = 1.4, atmD = 0.45, atmH = 3.5, rays = 0.25 },
		{ id = "night", clock = 22, bright = 1, expo = 0.3, sat = -0.05, con = 0.1, bri = 0.02, bloomI = 0.5, bloomT = 1.2, atmD = 0.3, atmH = 1 },
		{ id = "midnight", clock = 0, bright = 0.6, expo = 0.4, sat = -0.15, con = 0.15, bloomI = 0.4, bloomT = 1.2, atmD = 0.25, atmH = 0.5 },
		{ id = "cinema", clock = 15, bright = 2.2, expo = -0.1, sat = -0.1, con = 0.3, bloomI = 0.7, bloomT = 1.5, atmD = 0.3, atmH = 1.5, rays = 0.1 },
		{ id = "vivid", clock = 14, bright = 2.6, expo = 0, sat = 0.5, con = 0.15, bloomI = 0.5, bloomT = 1.8, atmD = 0.2, atmH = 0, rays = 0.1 },
	}

	local function setp(o, k, v)
		if o[k] ~= v then o[k] = v end
	end
	local function liveVal(k)
		if k == "clock" then return Lighting.ClockTime
		elseif k == "bright" then return Lighting.Brightness
		elseif k == "expo" then return Lighting.ExposureCompensation
		elseif k == "diff" then return Lighting.EnvironmentDiffuseScale
		elseif k == "spec" then return Lighting.EnvironmentSpecularScale
		elseif k == "atmD" or k == "atmH" then
			local a = S.atm or Lighting:FindFirstChildOfClass("Atmosphere")
			if S.atmOrig then return k == "atmD" and S.atmOrig.Density or S.atmOrig.Haze end
			if a then return k == "atmD" and a.Density or a.Haze end
			return 0
		end
		return FILL[k] or 0
	end
	local function getv(k)
		local v = set.shv and set.shv[k]
		if v ~= nil then return v end
		local ok, r = pcall(liveVal, k)
		return ok and r or (FILL[k] or 0)
	end

	-- Hiệu ứng: chỉ ghi vào những thuộc tính mà người dùng đã chỉnh (không đè lên chu kỳ ngày đêm của game nếu chưa đụng tới)
	local function step()
		local v = set.shv or {}
		local fx = S.fx
		pcall(function()
			if v.clock ~= nil then setp(Lighting, "ClockTime", v.clock) end
			if v.bright ~= nil then setp(Lighting, "Brightness", v.bright) end
			if v.expo ~= nil then setp(Lighting, "ExposureCompensation", v.expo) end
			if v.diff ~= nil then setp(Lighting, "EnvironmentDiffuseScale", v.diff) end
			if v.spec ~= nil then setp(Lighting, "EnvironmentSpecularScale", v.spec) end
			setp(fx.cc, "Saturation", v.sat or 0)
			setp(fx.cc, "Contrast", v.con or 0)
			setp(fx.cc, "Brightness", v.bri or 0)
			local bi = v.bloomI or 0
			setp(fx.bloom, "Enabled", bi > 0)
			setp(fx.bloom, "Intensity", bi)
			setp(fx.bloom, "Threshold", v.bloomT or 2)
			local ry = v.rays or 0
			setp(fx.rays, "Enabled", ry > 0)
			setp(fx.rays, "Intensity", ry)
			local bl = v.blur or 0
			setp(fx.blur, "Enabled", bl > 0)
			setp(fx.blur, "Size", bl)
			if S.atm then
				if v.atmD ~= nil then setp(S.atm, "Density", v.atmD) end
				if v.atmH ~= nil then setp(S.atm, "Haze", v.atmH) end
			end
		end)
	end

	local function engage()
		if S.on then return end
		S.on = true
		pcall(function()
			S.orig = { clock = Lighting.ClockTime, bright = Lighting.Brightness, expo = Lighting.ExposureCompensation,
				diff = Lighting.EnvironmentDiffuseScale, spec = Lighting.EnvironmentSpecularScale }
			S.fx = {
				cc = new("ColorCorrectionEffect", { Name = "ScarletCC" }, Lighting),
				bloom = new("BloomEffect", { Name = "ScarletBloom", Size = 24, Enabled = false }, Lighting),
				rays = new("SunRaysEffect", { Name = "ScarletRays", Spread = 0.6, Enabled = false }, Lighting),
				blur = new("BlurEffect", { Name = "ScarletBlur", Size = 0, Enabled = false }, Lighting),
			}
			local a = Lighting:FindFirstChildOfClass("Atmosphere")
			if a then
				S.atm, S.atmOrig, S.atmCreated = a, { Density = a.Density, Haze = a.Haze }, false
			else
				S.atm = new("Atmosphere", { Name = "ScarletAtm", Density = 0, Haze = 0 }, Lighting)
				S.atmOrig, S.atmCreated = { Density = 0, Haze = 0 }, true
			end
		end)
		S.conn = RunService.RenderStepped:Connect(step)
	end

	local function restoreEnv()
		local o, v = S.orig, set.shv
		if not (o and v) then return end
		pcall(function()
			if v.clock ~= nil and o.clock ~= nil then Lighting.ClockTime = o.clock end
			if v.bright ~= nil and o.bright ~= nil then Lighting.Brightness = o.bright end
			if v.expo ~= nil and o.expo ~= nil then Lighting.ExposureCompensation = o.expo end
			if v.diff ~= nil and o.diff ~= nil then Lighting.EnvironmentDiffuseScale = o.diff end
			if v.spec ~= nil and o.spec ~= nil then Lighting.EnvironmentSpecularScale = o.spec end
			if S.atm and S.atmOrig and not S.atmCreated then
				S.atm.Density, S.atm.Haze = S.atmOrig.Density, S.atmOrig.Haze
			end
		end)
	end

	local function disengage()
		if not S.on then return end
		S.on = false
		if S.conn then S.conn:Disconnect() S.conn = nil end
		restoreEnv()
		for _, o in pairs(S.fx) do pcall(function() o:Destroy() end) end
		S.fx = {}
		if S.atmCreated and S.atm then pcall(function() S.atm:Destroy() end) end
		S.atm, S.atmOrig, S.atmCreated, S.orig = nil, nil, false, nil
	end
	SHADER.shutdown = disengage
	screen.Destroying:Connect(disengage)

	---------------------------------------------------------------- Logo chữ V (giống logo chính)
	local prevScope = scope
	scope = "shui"
	local vlogo = new("TextButton", { Name = "ShaderLogo", Text = "", ZIndex = 10, Visible = false }, screen)
	corner(vlogo, 1000)
	bind(vlogo, "BackgroundColor3", "accent")
	local vt = new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = "V",
		Font = FONT_B, TextScaled = true, ZIndex = 11 }, vlogo)
	bind(vt, "TextColor3", "on")
	new("UIPadding", { PaddingTop = UDim.new(0.22, 0), PaddingBottom = UDim.new(0.22, 0) }, vt)
	SHADER.logo = vlogo

	-- Bảng chỉnh shader
	local panel = new("Frame", { Name = "ShaderPanel", Visible = false, ZIndex = 20, Active = true, BackgroundTransparency = 0.04 }, screen)
	bind(panel, "BackgroundColor3", "bg")
	corner(panel, 14)
	do
		local ps = new("UIStroke", { Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, panel)
		bind(ps, "Color", "border")
		bind(ps, "Transparency", "borderT")
	end
	local hdr = new("Frame", { Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1, Active = true }, panel)
	local ttl = textLabel(hdr, "", "ink", 16, FONT_B)
	ttl.Position, ttl.Size = UDim2.fromOffset(14, 0), UDim2.new(1, -54, 1, 0)
	local closeB = new("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0),
		Size = UDim2.fromOffset(30, 24), Text = "×", Font = FONT_B, TextSize = 18, BackgroundTransparency = 1 }, hdr)
	corner(closeB, 12)
	stroke(closeB)
	bind(closeB, "TextColor3", "ink")
	local scroll = new("ScrollingFrame", { Position = UDim2.fromOffset(0, 34), Size = UDim2.new(1, 0, 1, -34), BackgroundTransparency = 1,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 3 }, panel)
	bind(scroll, "ScrollBarImageColor3", "mute")
	new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, scroll)
	new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, scroll)
	scope = prevScope

	local function placeV(x, y)
		local vp, w = screen.AbsoluteSize, vlogo.Size.X.Offset
		x, y = clamp(x, 4, vp.X - w - 4), clamp(y, 4, vp.Y - w - 4)
		vlogo.Position = UDim2.fromOffset(x, y)
		return x, y
	end
	local function placePanel()
		local vp = screen.AbsoluteSize
		local pw, ph = math.min(320, vp.X - 16), math.min(440, vp.Y * 0.75)
		panel.Size = UDim2.fromOffset(pw, ph)
		local x, y
		if S.ppos then
			x, y = S.ppos[1], S.ppos[2]
		else
			local vx, vy, vw = vlogo.Position.X.Offset, vlogo.Position.Y.Offset, vlogo.Size.X.Offset
			x, y = vx + vw / 2 - pw / 2, vy + vw + 8
			if y + ph > vp.Y - 4 then y = vy - ph - 8 end
		end
		panel.Position = UDim2.fromOffset(clamp(x, 4, vp.X - pw - 4), clamp(y, 4, vp.Y - ph - 4))
	end
	function SHADER.layout()
		local w = logo.Size.X.Offset
		vlogo.Size = UDim2.fromOffset(w, w)
		if set.vpos then
			placeV(set.vpos[1], set.vpos[2])
		else
			local vp = screen.AbsoluteSize
			local x = logo.Position.X.Offset + w + 10
			if x + w > vp.X - 4 then x = logo.Position.X.Offset - w - 10 end
			placeV(x, logo.Position.Y.Offset)
		end
		if S.panelOpen then placePanel() end
	end
	function SHADER.look()
		local tr = 1 - (S.panelOpen and set.lo or set.lo * 0.75)
		vlogo.BackgroundTransparency = tr
		vt.TextTransparency = tr
	end

	---------------------------------------------------------------- Nội dung bảng
	local pconns = {}
	local buildPanel

	local function applyPreset(pr)
		if pr.id == "default" then
			restoreEnv()
			set.shv = {}
		else
			local v = {}
			for _, d in ipairs(SL) do
				local val = pr[d[1]]
				if val == nil then val = FILL[d[1]] end
				v[d[1]] = val
			end
			set.shv = v
		end
		set.shpreset = pr.id
		set.shon = true
		SHADER.apply()
		save()
		buildPanel()
	end

	local function shSlider(d)
		local key, min, max, step, fmtS = d[1], d[3], d[4], d[5], d[6]
		local row = baseRow(56, false)
		local lb = textLabel(row, T(d[2]), "ink", 16)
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
			local v = getv(key)
			local a = math.clamp((v - min) / (max - min), 0, 1)
			fill.Size = UDim2.new(a, 0, 1, 0)
			knob.Position = UDim2.new(a, 0, 0.5, 0)
			val.Text = string.format(fmtS, fmtS == "%d" and math.floor(v + 0.5) or v)
		end
		show()
		local dragging, autoOn = false, false
		local function setFrom(x)
			local a = math.clamp((x - barF.AbsolutePosition.X) / math.max(1, barF.AbsoluteSize.X), 0, 1)
			local v = math.clamp(math.floor((min + a * (max - min)) / step + 0.5) * step, min, max)
			set.shv = set.shv or {}
			set.shv[key] = v
			if not set.shon then
				set.shon = true
				autoOn = true
				SHADER.apply()
			end
			show()
			save()
		end
		hit.InputBegan:Connect(function(i)
			if isPress(i) then
				dragging = true
				scroll.ScrollingEnabled = false
				setFrom(i.Position.X)
			end
		end)
		table.insert(pconns, UIS.InputChanged:Connect(function(i)
			if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
				setFrom(i.Position.X)
			end
		end))
		table.insert(pconns, UIS.InputEnded:Connect(function(i)
			if dragging and isPress(i) then
				dragging = false
				scroll.ScrollingEnabled = true
				if autoOn then   -- công tắc "Bật shader" vừa tự bật: vẽ lại bảng để công tắc đúng trạng thái
					autoOn = false
					local y = scroll.CanvasPosition.Y
					buildPanel()
					task.defer(function() scroll.CanvasPosition = Vector2.new(0, y) end)
				end
			end
		end))
		return row
	end

	function buildPanel()
		for _, c in ipairs(pconns) do pcall(function() c:Disconnect() end) end
		pconns = {}
		local prev = scope
		scope = "sh"
		binds.sh = {}
		clear(scroll)
		ttl.Text = T("sh_title")
		putSafe(scroll, function()
			return toggleRow(T("sh_on"), set.shon, function(v)
				set.shon = v
				SHADER.apply()
				save()
			end)
		end)
		put(scroll, heading(T("sh_presets")))
		local opts = {}
		for i, pr in ipairs(PRE) do opts[i] = { pr.id, T("p_" .. pr.id) } end
		putSafe(scroll, function()
			return chipBar(opts, set.shpreset or "", function(id)
				for _, pr in ipairs(PRE) do
					if pr.id == id then applyPreset(pr) break end
				end
			end)
		end)
		put(scroll, heading(T("sh_adjust")))
		for _, d in ipairs(SL) do
			putSafe(scroll, function() return shSlider(d) end)
		end
		scope = prev
	end

	local function showPanel(b)
		S.panelOpen = b
		if b then
			buildPanel()
			placePanel()
			panel.Visible = true
		else
			panel.Visible = false
			for _, c in ipairs(pconns) do pcall(function() c:Disconnect() end) end
			pconns = {}
		end
		SHADER.look()
	end
	closeB.MouseButton1Click:Connect(function() showPanel(false) end)

	-- kéo bảng bằng thanh tiêu đề; kéo logo V để đổi chỗ, chạm để mở/đóng bảng
	track(draggable(hdr,
		function() return panel.Position.X.Offset, panel.Position.Y.Offset end,
		function(x, y)
			local vp, sz = screen.AbsoluteSize, panel.AbsoluteSize
			x, y = clamp(x, 4, vp.X - sz.X - 4), clamp(y, 4, vp.Y - sz.Y - 4)
			panel.Position = UDim2.fromOffset(x, y)
			S.ppos = { x, y }
		end))
	track(draggable(vlogo,
		function() return vlogo.Position.X.Offset, vlogo.Position.Y.Offset end,
		function(x, y)
			local nx, ny = placeV(x, y)
			set.vpos = { nx, ny }
			if S.panelOpen and not S.ppos then placePanel() end
		end,
		function() showPanel(not S.panelOpen) end,
		save))

	function SHADER.apply()
		if set.shader then
			vlogo.Visible = true
			SHADER.layout()
			SHADER.look()
			if set.shon then engage() else disengage() end
			if S.panelOpen then buildPanel() end
		else
			disengage()
			if S.panelOpen then showPanel(false) end
			vlogo.Visible = false
		end
	end
	SHADER.apply()
end

-- Skill đã bật từ lần lưu trước thì chạy lại script
for _, it in ipairs(items) do
	for _, k in ipairs(it.skills) do
		if k.on and not startSkill(k, it.name) then k.on = false end
	end
end
refreshAll()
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
