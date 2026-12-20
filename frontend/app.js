"use strict";

// ---------- Yardımcılar ----------
const $ = (sel, root = document) => root.querySelector(sel);
const $$ = (sel, root = document) => [...root.querySelectorAll(sel)];

const state = {
  userId: 1,            // aktif kullanıcı (giriş yapmış kullanıcıyı temsil eder)
  profileUserId: 1,     // profil sayfasında görüntülenen kullanıcı
  users: [],
  genres: [],
  genreId: null,        // Keşfet'te seçili tür filtresi
  songs: [],
  likes: new Set(),
  ratings: new Map(),
  myPlaylists: [],
  selected: new Set(),  // Keşfet'te işaretlenen şarkılar
  currentPlaylist: null,
  recMethod: "hibrit",
};

const TABS = ["discover", "playlists", "profile", "trending", "recs"];
const MONTHS = ["Ocak", "Şubat", "Mart", "Nisan", "Mayıs", "Haziran", "Temmuz", "Ağustos", "Eylül", "Ekim", "Kasım", "Aralık"];
const SOURCE_LABEL = { sosyal: "Sosyal", icerik: "İçerik", isbirlikci: "İşbirlikçi" };
const REC_HINT = {
  hibrit: "Hibrit öneri (get_recommendations): sosyal 0,3 · içerik 0,3 · işbirlikçi 0,4 ağırlıklarıyla birleştirilir; birden fazla yöntemin önerdiği şarkılar öne çıkar.",
  sosyal: "Sosyal öneri (rec_social): takip ettiğin kullanıcıların son 30 günde dinledikleri.",
  icerik: "İçerik tabanlı öneri (rec_content): en çok dinlediğin türlerden henüz dinlemediğin şarkılar.",
  isbirlikci: "İşbirlikçi öneri (rec_collaborative): dinleme alışkanlıkları sana benzeyen kullanıcıların dinledikleri.",
};
// Tür numarasına göre kapak renkleri (1 Pop … 8 Türk Halk Müziği)
const GENRE_COLORS = { 1: "#ec4899", 2: "#ef4444", 3: "#8b5cf6", 4: "#f97316", 5: "#06b6d4", 6: "#ca8a04", 7: "#6366f1", 8: "#16a34a" };
const AVATAR_COLORS = ["#7c4dff", "#3b6ff5", "#d9761c", "#c026d3", "#ec4899", "#0d7d9a", "#ca8a04", "#10a37f"];

const ICON = {
  note: '<svg viewBox="0 0 24 24"><path d="M9 18V5l11-2v13"/><circle cx="6" cy="18" r="3"/><circle cx="17" cy="16" r="3"/></svg>',
  play: '<svg viewBox="0 0 24 24"><path d="M7 4.5v15l12.5-7.5z"/></svg>',
  skip: '<svg viewBox="0 0 24 24"><path d="m5 5 10 7-10 7z"/><path d="M19 5v14"/></svg>',
  heart: '<svg viewBox="0 0 24 24"><path d="M12 20.5s-7.5-4.6-9.4-9.1C1.3 8.2 3.4 4.5 7 4.5c2 0 3.6 1.1 5 2.9 1.4-1.8 3-2.9 5-2.9 3.6 0 5.7 3.7 4.4 6.9-1.9 4.5-9.4 9.1-9.4 9.1z"/></svg>',
  plus: '<svg viewBox="0 0 24 24"><path d="M12 5v14M5 12h14"/></svg>',
  disc: '<svg viewBox="0 0 24 24"><circle cx="12" cy="12" r="9"/><circle cx="12" cy="12" r="2.5"/></svg>',
  tag: '<svg viewBox="0 0 24 24"><path d="M3 12V4h8l10 10-8 8z"/><circle cx="7.5" cy="7.5" r="1.5"/></svg>',
  users: '<svg viewBox="0 0 24 24"><circle cx="9" cy="8" r="3.5"/><path d="M2.5 20c0-3.6 3-5.5 6.5-5.5s6.5 1.9 6.5 5.5"/><path d="M16 4.6a3.5 3.5 0 0 1 0 6.8M18 14.7c2.2.6 3.5 2.4 3.5 5.3"/></svg>',
  headphones: '<svg viewBox="0 0 24 24"><path d="M3 18v-6a9 9 0 0 1 18 0v6"/><rect x="2.5" y="14" width="5" height="7" rx="2"/><rect x="16.5" y="14" width="5" height="7" rx="2"/></svg>',
};

function esc(value) {
  return String(value ?? "").replace(/[&<>"']/g, c => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));
}
function dur(sec) {
  sec = Number(sec) || 0;
  return `${Math.floor(sec / 60)}:${String(sec % 60).padStart(2, "0")}`;
}
function minutes(sec) { return `${Math.round((Number(sec) || 0) / 60)} dk`; }
function dateTR(value) {
  return value ? new Date(value).toLocaleString("tr-TR", { day: "2-digit", month: "short", hour: "2-digit", minute: "2-digit" }) : "";
}
function fmt(n) { return Number(n || 0).toLocaleString("tr-TR"); }
function store(key, value) { try { localStorage.setItem(key, value); } catch { /* depolama kapalı olabilir */ } }
function load(key) { try { return localStorage.getItem(key); } catch { return null; } }

function genreColor(genre) {
  if (typeof genre === "number") return GENRE_COLORS[genre] ?? "#64748b";
  const g = state.genres.find(x => x.name === genre);
  return g ? GENRE_COLORS[g.genre_id] ?? "#64748b" : "#64748b";
}
function cover(color, cls = "") { return `<div class="cover ${cls}" style="--c:${color}">${ICON.note}</div>`; }
function mosaic(colors, cls = "lg") {
  if (!colors.length) return cover("#94a3b8", cls);
  if (colors.length < 4) return cover(colors[0], cls);
  return `<div class="cover mosaic ${cls}">${colors.slice(0, 4).map(c => `<span style="--c:${c}"></span>`).join("")}</div>`;
}
function avatarColor(id) { return AVATAR_COLORS[(Number(id) - 1) % AVATAR_COLORS.length]; }
function avatar(id, cls = "") { return `<div class="avatar ${cls}" style="--c:${avatarColor(id)}">${id}</div>`; }
function genreTag(name) { return `<span class="genre-tag"><i style="--c:${genreColor(name)}"></i>${esc(name)}</span>`; }

async function api(path, options = {}) {
  const init = { method: options.method || "GET", headers: { "Content-Type": "application/json" } };
  if (options.body !== undefined) init.body = JSON.stringify(options.body);
  const res = await fetch(`/api${path}`, init);
  const data = await res.json().catch(() => null);
  if (!res.ok) {
    let msg = data?.detail;
    if (Array.isArray(msg)) msg = msg.map(d => d.msg).join("; ");
    throw new Error(msg || `İstek başarısız (${res.status})`);
  }
  return data;
}

function toast(message, detail = "", isError = false) {
  const el = document.createElement("div");
  el.className = "toast" + (isError ? " error" : "");
  el.innerHTML = `<div class="t-ico">${isError ? "!" : "✓"}</div><div><b>${esc(message)}</b>${detail ? `<small>${esc(detail)}</small>` : ""}</div>`;
  $("#toasts").append(el);
  setTimeout(() => el.remove(), isError ? 8000 : 5000);
}
const fail = err => toast(err.message, "", true);

// ---------- Sayfalar ----------
function showTab(name) {
  if (!TABS.includes(name)) name = "discover";
  $$(".nav-item").forEach(b => b.classList.toggle("active", b.dataset.tab === name));
  $$(".panel").forEach(p => p.classList.toggle("active", p.id === `tab-${name}`));
  store("tab", name);
  history.replaceState(null, "", `#${name}`);
  if (name === "playlists") loadPlaylistList();
  if (name === "profile") loadProfile();
  if (name === "trending") loadTrending();
  if (name === "recs") loadRecs();
}
$$(".nav-item").forEach(btn => btn.addEventListener("click", () => showTab(btn.dataset.tab)));

// ---------- Aktif kullanıcı ----------
async function loadUserData() {
  const [likes, ratings, playlists] = await Promise.all([
    api(`/users/${state.userId}/likes`),
    api(`/users/${state.userId}/ratings`),
    api(`/playlists?user_id=${state.userId}`),
  ]);
  state.likes = new Set(likes.map(l => l.song_id));
  state.ratings = new Map(ratings.map(r => [r.song_id, r.rating]));
  state.myPlaylists = playlists;
  renderTargetPlaylists();
}

function renderTargetPlaylists() {
  const sel = $("#target-playlist");
  const prev = sel.value;
  sel.innerHTML = state.myPlaylists.length
    ? state.myPlaylists.map(p => `<option value="${p.playlist_id}">${esc(p.name)}</option>`).join("")
    : `<option value="">(listen yok)</option>`;
  if (state.myPlaylists.some(p => String(p.playlist_id) === prev)) sel.value = prev;
}

function renderActiveAvatar() {
  const a = $("#active-avatar");
  a.textContent = state.userId;
  a.style.setProperty("--c", avatarColor(state.userId));
  const user = state.users.find(u => u.user_id === state.userId);
  $("#hero-title").textContent = user ? `Merhaba, ${user.username} 👋` : "Merhaba!";
}
$$("[data-goto]").forEach(b => b.addEventListener("click", () => showTab(b.dataset.goto)));

$("#active-user").addEventListener("change", async e => {
  state.userId = Number(e.target.value);
  state.profileUserId = state.userId;
  $("#profile-user").value = state.userId;
  store("user", state.userId);
  renderActiveAvatar();
  state.selected.clear();
  updateSelectionButton();
  try {
    await loadUserData();
    renderSongs();
    const tab = $(".nav-item.active")?.dataset.tab;
    if (tab && tab !== "discover") showTab(tab);
  } catch (err) { fail(err); }
});

// ---------- Keşfet ----------
async function loadStats() {
  try {
    const h = await api("/health");
    const cards = [
      { label: "Şarkı", value: h.songs, icon: ICON.disc, c: "#7c4dff" },
      { label: "Tür", value: state.genres.length, icon: ICON.tag, c: "#8b5cf6" },
      { label: "Kullanıcı", value: h.users, icon: ICON.users, c: "#3b6ff5" },
      { label: "Dinleme", value: h.listens, icon: ICON.headphones, c: "#d9761c" },
    ];
    $("#stats-row").innerHTML = cards.map(x => `
      <div class="stat-card"><div class="ico" style="--c:${x.c}">${x.icon}</div>
        <div><b>${fmt(x.value)}</b><span>${x.label}</span></div></div>`).join("");
  } catch (err) { fail(err); }
}

function renderGenrePills() {
  const total = state.genres.reduce((sum, g) => sum + g.song_count, 0);
  $("#genre-pills").innerHTML =
    `<button class="pill${state.genreId === null ? " on" : ""}" data-genre="">Tümü <small>${total}</small></button>` +
    state.genres.map(g => `<button class="pill${state.genreId === g.genre_id ? " on" : ""}" data-genre="${g.genre_id}">
      <i style="--c:${GENRE_COLORS[g.genre_id]}"></i>${esc(g.name)} <small>${g.song_count}</small></button>`).join("");
}
$("#genre-pills").addEventListener("click", e => {
  const b = e.target.closest("button[data-genre]");
  if (!b) return;
  state.genreId = b.dataset.genre ? Number(b.dataset.genre) : null;
  renderGenrePills();
  loadSongs();
});

let searchTimer;
$("#song-search").addEventListener("input", () => { clearTimeout(searchTimer); searchTimer = setTimeout(loadSongs, 250); });

async function loadSongs() {
  const params = new URLSearchParams();
  const q = $("#song-search").value.trim();
  if (q) params.set("search", q);
  if (state.genreId !== null) params.set("genre_id", state.genreId);
  try {
    state.songs = await api(`/songs?${params}`);
    renderSongs();
  } catch (err) { fail(err); }
}

function renderSongs() {
  $("#song-rows").innerHTML = state.songs.map(s => {
    const liked = state.likes.has(s.song_id);
    const picked = state.selected.has(s.song_id);
    const rating = state.ratings.get(s.song_id) ?? "";
    const options = ["", 1, 2, 3, 4, 5].map(v =>
      `<option value="${v}"${String(v) === String(rating) ? " selected" : ""}>${v === "" ? "Puan ver" : "★".repeat(v)}</option>`).join("");
    return `<div class="song-row${picked ? " picked" : ""}" data-id="${s.song_id}">
      <input type="checkbox" class="pick"${picked ? " checked" : ""} aria-label="Seç">
      <span class="song-id">${s.song_id}</span>
      <div class="song-main">${cover(GENRE_COLORS[s.genre_id])}
        <div><b>${esc(s.title)}</b><span>${esc(s.artist)} · ${esc(s.album)}</span></div></div>
      ${genreTag(s.genre)}
      <span class="num muted">${dur(s.duration_sec)}</span>
      <div class="actions">
        <button class="icon-btn play" data-act="play" title="Dinle (tam süre)">${ICON.play}</button>
        <button class="icon-btn" data-act="skip" title="Atla (10 saniye)">${ICON.skip}</button>
        <button class="icon-btn${liked ? " liked" : ""}" data-act="like" title="${liked ? "Beğeniyi kaldır" : "Beğen"}">${ICON.heart}</button>
        <button class="icon-btn" data-act="add" title="Hedef listeye ekle">${ICON.plus}</button>
      </div>
      <select class="rating" aria-label="Puan">${options}</select>
    </div>`;
  }).join("") || `<div class="pl-empty">Aramana uyan şarkı bulunamadı.</div>`;
}

$("#song-rows").addEventListener("click", async e => {
  const btn = e.target.closest("button[data-act]");
  if (!btn) return;
  const id = Number(btn.closest(".song-row").dataset.id);
  const song = state.songs.find(s => s.song_id === id);
  btn.disabled = true;
  try {
    const act = btn.dataset.act;
    if (act === "play" || act === "skip") {
      const seconds = act === "play" ? song.duration_sec : 10;
      const r = await api("/listens", { method: "POST", body: { user_id: state.userId, song_id: id, duration_listened_sec: seconds } });
      if (r.skipped) toast(`"${song.title}" atlandı`, `${seconds} sn dinleme → trg_auto_skip tetikleyicisi atlama kaydı oluşturdu`);
      else toast(`"${song.title}" dinlendi`, `${dur(seconds)} dinleme kaydedildi (dinleme no ${r.listen_id})`);
      loadStats();
    } else if (act === "like") {
      if (state.likes.has(id)) {
        await api(`/likes/${state.userId}/${id}`, { method: "DELETE" });
        state.likes.delete(id);
        toast(`"${song.title}" beğenilerden çıkarıldı`);
      } else {
        await api("/likes", { method: "POST", body: { user_id: state.userId, song_id: id } });
        state.likes.add(id);
        toast(`"${song.title}" beğenildi`);
      }
      renderSongs();
    } else if (act === "add") {
      const pid = Number($("#target-playlist").value);
      if (!pid) throw new Error("Aktif kullanıcının listesi yok; önce bir liste oluştur.");
      const p = await api(`/playlists/${pid}/songs`, { method: "POST", body: { song_id: id } });
      const pos = p.songs.find(s => s.song_id === id)?.position;
      toast(`"${song.title}" → ${p.name}`, `add_song_to_playlist saklı yordamı: ${pos}. sıraya eklendi`);
      await loadUserData();
    }
  } catch (err) { fail(err); } finally { btn.disabled = false; }
});

$("#song-rows").addEventListener("change", async e => {
  const row = e.target.closest(".song-row");
  if (!row) return;
  const id = Number(row.dataset.id);
  if (e.target.classList.contains("pick")) {
    if (e.target.checked) state.selected.add(id); else state.selected.delete(id);
    row.classList.toggle("picked", e.target.checked);
    updateSelectionButton();
    return;
  }
  if (e.target.classList.contains("rating")) {
    const value = Number(e.target.value);
    if (!value) return;
    try {
      await api("/ratings", { method: "PUT", body: { user_id: state.userId, song_id: id, rating: value } });
      state.ratings.set(id, value);
      toast(`${"★".repeat(value)} puan kaydedildi`, "PUT /api/ratings (MERGE)");
    } catch (err) { fail(err); }
  }
});

function updateSelectionButton() {
  const b = $("#new-from-selection");
  b.textContent = `Seçilenlerle yeni liste (${state.selected.size})`;
  b.disabled = state.selected.size === 0;
}
$("#new-from-selection").addEventListener("click", () => {
  $("#create-songs").value = [...state.selected].join(", ");
  showTab("playlists");
  $("#create-name").focus();
});

// ---------- Çalma listeleri ----------
$("#only-mine").addEventListener("change", loadPlaylistList);
$("#playlist-list").addEventListener("click", e => {
  const li = e.target.closest("li[data-id]");
  if (li) openPlaylist(Number(li.dataset.id));
});

async function loadPlaylistList() {
  try {
    const lists = await api($("#only-mine").checked ? `/playlists?user_id=${state.userId}` : "/playlists");
    $("#playlist-list").innerHTML = lists.map(p => `
      <li class="pl-item${state.currentPlaylist === p.playlist_id ? " selected" : ""}" data-id="${p.playlist_id}">
        ${cover(AVATAR_COLORS[(p.playlist_id - 1) % AVATAR_COLORS.length])}
        <div class="meta"><b>${esc(p.name)}</b><span>${esc(p.owner)} · ${p.song_count} şarkı · ${minutes(p.total_sec)}</span></div>
        <span class="badge${p.is_public ? " public" : ""}">${p.is_public ? "Açık" : "Gizli"}</span>
      </li>`).join("") || `<li class="pl-empty">Henüz liste yok.</li>`;
    const stillThere = lists.some(p => p.playlist_id === state.currentPlaylist);
    if (!stillThere && lists.length) {
      const first = lists.find(p => p.owner_id === state.userId) ?? lists[0];
      await openPlaylist(first.playlist_id);
    } else if (!lists.length) {
      state.currentPlaylist = null;
      renderPlaylistDetail(null);
    }
  } catch (err) { fail(err); }
}

async function openPlaylist(id) {
  try {
    const p = await api(`/playlists/${id}`);
    state.currentPlaylist = id;
    renderPlaylistDetail(p);
    $$("#playlist-list li").forEach(li => li.classList.toggle("selected", Number(li.dataset.id) === id));
  } catch (err) { fail(err); }
}

async function afterPlaylistChange() {
  await Promise.all([loadPlaylistList(), loadUserData()]);
}

function renderPlaylistDetail(p) {
  const box = $("#playlist-detail");
  if (!p) {
    box.className = "card empty";
    box.textContent = "Soldan bir liste seç.";
    return;
  }
  const total = p.songs.reduce((sum, s) => sum + s.duration_sec, 0);
  box.className = "card";
  box.innerHTML = `
    <div class="pl-hero">
      ${mosaic(p.songs.map(s => GENRE_COLORS[s.genre_id]))}
      <div class="info">
        <span class="eyebrow">${p.is_public ? "Herkese açık liste" : "Gizli liste"} · no ${p.playlist_id}</span>
        <h2>${esc(p.name)}</h2>
        <span class="sub"><b>${esc(p.owner)}</b> · ${p.songs.length} şarkı · ${dur(total)} · ${dateTR(p.created_at)}</span>
      </div>
    </div>
    <div class="edit-row">
      <label>Liste adı <input id="pl-name" value="${esc(p.name)}" maxlength="100"></label>
      <label class="switch"><input type="checkbox" id="pl-public"${p.is_public ? " checked" : ""}><span></span> Herkese açık</label>
      <button class="btn primary" id="pl-save">Kaydet</button>
      <button class="btn danger" id="pl-delete">Listeyi sil</button>
    </div>
    <div class="tracks">${p.songs.map(s => `
      <div class="track">
        <span class="pos">${s.position}</span>
        <div class="song-main">${cover(GENRE_COLORS[s.genre_id])}<div><b>${esc(s.title)}</b><span>${esc(s.artist)}</span></div></div>
        ${genreTag(s.genre)}
        <span class="num muted">${dur(s.duration_sec)}</span>
        <button class="btn sm" data-remove="${s.song_id}">Çıkar</button>
      </div>`).join("") || `<div class="pl-empty">Bu listede şarkı yok. Keşfet sayfasından ＋ ile ekleyebilirsin.</div>`}
    </div>`;

  $("#pl-save").onclick = async () => {
    try {
      const updated = await api(`/playlists/${p.playlist_id}`, {
        method: "PUT", body: { name: $("#pl-name").value.trim() || null, is_public: $("#pl-public").checked },
      });
      toast("Liste güncellendi", `PUT /api/playlists/${p.playlist_id}`);
      renderPlaylistDetail(updated);
      await afterPlaylistChange();
    } catch (err) { fail(err); }
  };
  $("#pl-delete").onclick = async () => {
    if (!confirm(`"${p.name}" listesi silinsin mi? Listedeki şarkı kayıtları da silinir (ON DELETE CASCADE).`)) return;
    try {
      await api(`/playlists/${p.playlist_id}`, { method: "DELETE" });
      toast(`"${p.name}" silindi`, `DELETE /api/playlists/${p.playlist_id} · bağlı kayıtlar CASCADE ile silindi`);
      state.currentPlaylist = null;
      renderPlaylistDetail(null);
      await afterPlaylistChange();
    } catch (err) { fail(err); }
  };
  box.querySelector(".tracks").onclick = async e => {
    const b = e.target.closest("button[data-remove]");
    if (!b) return;
    try {
      const updated = await api(`/playlists/${p.playlist_id}/songs/${b.dataset.remove}`, { method: "DELETE" });
      toast("Şarkı listeden çıkarıldı", "Sonraki şarkıların sıra numaraları güncellendi");
      renderPlaylistDetail(updated);
      await afterPlaylistChange();
    } catch (err) { fail(err); }
  };
}

$("#create-form").addEventListener("submit", async e => {
  e.preventDefault();
  const name = $("#create-name").value.trim();
  const ids = $("#create-songs").value.split(/[\s,;]+/).filter(Boolean).map(Number);
  if (!ids.length || ids.some(n => !Number.isInteger(n) || n <= 0)) {
    toast("Şarkı numaralarını virgülle ayırarak yaz", "Örnek: 1, 11, 31", true);
    return;
  }
  const countBefore = (await api("/playlists").catch(() => [])).length;
  try {
    const p = await api("/playlists", { method: "POST", body: { owner_id: state.userId, name, song_ids: ids } });
    toast(`"${p.name}" oluşturuldu (COMMIT)`, `${p.songs.length} şarkı eklendi · toplam liste sayısı ${countBefore} → ${countBefore + 1}`);
    $("#create-form").reset();
    state.selected.clear();
    updateSelectionButton();
    renderSongs();
    state.currentPlaylist = p.playlist_id;
    renderPlaylistDetail(p);
    await afterPlaylistChange();
  } catch (err) {
    const countAfter = (await api("/playlists").catch(() => [])).length;
    toast("İşlem geri alındı (ROLLBACK)", `${err.message} · toplam liste sayısı ${countBefore} → ${countAfter}`, true);
  }
});

// ---------- Profil ----------
$("#profile-user").addEventListener("change", e => { state.profileUserId = Number(e.target.value); loadProfile(); });
$("#wrapped-year").addEventListener("change", loadWrapped);
["#followers", "#following"].forEach(sel => $(sel).addEventListener("click", e => {
  const li = e.target.closest("li[data-user]");
  if (!li) return;
  state.profileUserId = Number(li.dataset.user);
  $("#profile-user").value = state.profileUserId;
  loadProfile();
}));

async function loadProfile() {
  const id = state.profileUserId;
  const isMe = id === state.userId;
  try {
    const [u, followers, following, history, myFollowing] = await Promise.all([
      api(`/users/${id}`),
      api(`/users/${id}/followers`),
      api(`/users/${id}/following`),
      api(`/users/${id}/listens?limit=15`),
      isMe ? Promise.resolve([]) : api(`/users/${state.userId}/following`),
    ]);
    const iFollow = myFollowing.some(f => f.user_id === id);
    const born = u.birth_date ? ` · ${new Date(u.birth_date).getFullYear()} doğumlu` : "";
    const stat = (v, l) => `<div class="bstat"><b>${fmt(v)}</b><span>${l}</span></div>`;
    $("#profile-card").innerHTML = `
      <div class="banner-inner">
        <div class="banner-who">
          ${avatar(u.user_id, "xl")}
          <div><h2>${esc(u.username)}</h2><p>${esc(u.country ?? "")}${born}</p></div>
        </div>
        <div class="banner-stats">
          ${stat(u.takipci_sayisi, "Takipçi")}${stat(u.takip_sayisi, "Takip")}${stat(u.playlist_sayisi, "Liste")}
          ${stat(u.dinleme_sayisi, "Dinleme")}${stat(u.yorum_sayisi, "Yorum")}
        </div>
        ${isMe ? `<span class="badge public">Aktif kullanıcı</span>`
               : `<button class="btn ${iFollow ? "ghost-light" : "light"}" id="follow-btn">${iFollow ? "Takibi bırak" : "Takip et"}</button>`}
      </div>
      <div class="banner-foot">Sayılar <code>user_profile_summary</code> view'ından gelir · takipçi sayısını takip eklenip silindikçe <code>trg_follower_count</code> tetikleyicisi günceller.</div>`;
    if (!isMe) {
      $("#follow-btn").onclick = async () => {
        try {
          const r = iFollow
            ? await api(`/follows/${state.userId}/${id}`, { method: "DELETE" })
            : await api("/follows", { method: "POST", body: { follower_id: state.userId, followed_id: id } });
          toast(iFollow ? `${u.username} takipten çıkarıldı` : `${u.username} takip edildi`,
                `Takipçi sayısı ${r.follower_count_before} → ${r.follower_count_after} (trg_follower_count)`);
          loadProfile();
        } catch (err) { fail(err); }
      };
    }
    const person = p => `<li data-user="${p.user_id}">${avatar(p.user_id, "sm")}<span>${esc(p.username)}</span><small>#${p.user_id}</small></li>`;
    $("#followers").innerHTML = followers.map(person).join("") || `<li class="empty-li">Takipçi yok</li>`;
    $("#following").innerHTML = following.map(person).join("") || `<li class="empty-li">Kimseyi takip etmiyor</li>`;
    $("#history").innerHTML = history.map(h => `
      <li>${cover(genreColor(h.genre))}
        <div class="meta"><b>${esc(h.title)}</b><span>${esc(h.artist)} · ${dateTR(h.listened_at)}</span></div>
        ${h.skipped ? `<span class="badge skip">Atlandı · ${h.duration_listened_sec} sn</span>`
                    : `<span class="num muted">${dur(h.duration_listened_sec)}</span>`}</li>`).join("")
      || `<li class="empty-li">Henüz dinleme yok</li>`;
    await loadWrapped();
  } catch (err) { fail(err); }
}

async function loadWrapped() {
  const id = state.profileUserId;
  const year = Number($("#wrapped-year").value) || 2026;
  try {
    const w = await api(`/users/${id}/wrapped?year=${year}`);
    const t = w.totals ?? { toplam_dakika: 0, toplam_dinleme: 0 };
    const songs = w.top_songs.map(s => `<li><span>${esc(s.sarki)} <small>· ${esc(s.sanatci)} · ${s.dinlenme_sayisi} kez</small></span></li>`).join("");
    const artists = w.top_artists.map(a => `<li><span>${esc(a.sanatci)} <small>· ${a.dinlenme_sayisi} dinleme</small></span></li>`).join("");
    const fav = w.favorite_genre?.favori_tur;
    $("#wrapped").innerHTML = `
      <div class="wrapped-head"><h2>${year} yılın özeti</h2><span>Kaynak: <code>yearly_wrapped</code> saklı yordamı</span></div>
      <div class="w-tiles">
        <div class="w-tile" style="--c:#c4b0ff"><b>${fmt(t.toplam_dakika)}</b><span>dakika dinleme</span></div>
        <div class="w-tile" style="--c:#8fb0ff"><b>${fmt(t.toplam_dinleme)}</b><span>dinleme</span></div>
        <div class="w-tile" style="--c:${fav ? genreColor(fav) : "#fff"}"><b>${esc(fav ?? "—")}</b><span>favori tür</span></div>
        <div class="w-tile" style="--c:#ffb86b"><b>${w.most_active_month ? MONTHS[w.most_active_month.ay - 1] : "—"}</b><span>en aktif ay</span></div>
      </div>
      <div class="w-lists">
        <div><h3>En çok dinlenen şarkılar</h3><ol>${songs || "<li><small>Bu yıl için veri yok</small></li>"}</ol></div>
        <div><h3>En çok dinlenen sanatçılar</h3><ol>${artists || "<li><small>Bu yıl için veri yok</small></li>"}</ol></div>
      </div>`;
  } catch (err) { fail(err); }
}

// ---------- Trendler ----------
async function loadTrending() {
  try {
    const rows = await api("/trending");
    const max = Math.max(1, ...rows.map(r => r.listen_count_14d));
    $("#podium").innerHTML = rows.slice(0, 3).map((r, i) => `
      <div class="podium-card" style="--c:${genreColor(r.genre)}">
        <span class="rank">${i + 1}</span>
        ${cover("transparent", "md")}
        <div><b>${esc(r.title)}</b><span>${esc(r.artist)} · ${esc(r.genre)}</span><br>
          <span class="count">${r.listen_count_14d} dinleme · ${r.listener_count_14d} dinleyici</span></div>
      </div>`).join("");
    $("#trending-rows").innerHTML = rows.length ? `
      <div class="trend-row head"><span>#</span><span>Şarkı</span><span>Tür</span><span>Dinlenme (14 gün)</span><span class="num">Dinleyici</span></div>` +
      rows.map((r, i) => `
      <div class="trend-row">
        <span class="rk">${i + 1}</span>
        <div class="song-main">${cover(genreColor(r.genre))}<div><b>${esc(r.title)}</b><span>${esc(r.artist)}</span></div></div>
        ${genreTag(r.genre)}
        <div class="bar-cell"><div class="bar"><i style="width:${(r.listen_count_14d / max * 100).toFixed(1)}%"></i></div><span class="num">${r.listen_count_14d}</span></div>
        <span class="num muted">${r.listener_count_14d}</span>
      </div>`).join("")
      : `<div class="pl-empty">Son 14 günde dinleme yok; 03b_interactions_data.sql yeniden çalıştırılmalı.</div>`;
  } catch (err) { fail(err); }
}

// ---------- Öneriler ----------
$("#rec-method").addEventListener("click", e => {
  const b = e.target.closest("button[data-method]");
  if (!b) return;
  state.recMethod = b.dataset.method;
  $$("#rec-method button").forEach(x => x.classList.toggle("on", x === b));
  loadRecs();
});

async function loadRecs() {
  $("#rec-hint").textContent = REC_HINT[state.recMethod];
  try {
    const rows = await api(`/users/${state.userId}/recommendations?method=${state.recMethod}`);
    const max = Math.max(0.0001, ...rows.map(r => Number(r.score)));
    $("#rec-list").innerHTML = rows.map((r, i) => {
      const chips = String(r.sources || "").split(",").map(x => x.trim()).filter(Boolean)
        .map(src => `<span class="chip ${esc(src)}">${SOURCE_LABEL[src] ?? esc(src)}</span>`).join("");
      return `<div class="rec-card">
        ${cover(genreColor(r.genre), "md")}
        <div class="body">
          <div class="title-line"><b>${esc(r.title)}</b><span class="rk">#${i + 1}</span></div>
          <span class="artist">${esc(r.artist)} · ${esc(r.genre)}</span>
          <div class="chips">${chips}</div>
          <div class="score"><div class="bar"><i style="width:${(Number(r.score) / max * 100).toFixed(1)}%"></i></div>${Number(r.score).toFixed(3)}</div>
        </div>
      </div>`;
    }).join("") || `<div class="rec-empty">Bu yöntem için öneri bulunamadı.</div>`;
  } catch (err) { fail(err); }
}

// ---------- Başlangıç ----------
async function init() {
  try {
    [state.users, state.genres] = await Promise.all([api("/users"), api("/genres")]);
  } catch (err) {
    toast("API'ye ya da veritabanına ulaşılamadı", err.message, true);
    return;
  }
  const options = state.users.map(u => `<option value="${u.user_id}">${esc(u.username)}</option>`).join("");
  $("#active-user").innerHTML = options;
  $("#profile-user").innerHTML = options;

  let saved = Number(load("user")) || 1;
  if (!state.users.some(u => u.user_id === saved)) saved = state.users[0]?.user_id ?? 1;
  state.userId = state.profileUserId = saved;
  $("#active-user").value = saved;
  $("#profile-user").value = saved;
  renderActiveAvatar();
  renderGenrePills();

  try {
    await Promise.all([loadUserData(), loadSongs(), loadStats()]);
  } catch (err) { fail(err); }
  const hashTab = location.hash.slice(1);
  showTab(TABS.includes(hashTab) ? hashTab : (load("tab") || "discover"));
}

init();
