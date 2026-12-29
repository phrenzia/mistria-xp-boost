// Mistria XP Boost
//
// Everything that gives skill XP gives three times as much. The game hands out all skill XP in one place, and this
// changes the amount there, so levels, unlocks and achievements follow by themselves. XP you already have stays as it is.

#macro XPBOOST_VERSION "0.1.0"
#macro XPBOOST_NAME "xpboost"

function xpboost_rt() {
    if (global[$ "__xpboost"] == undefined) {
        global.__xpboost = {
            registered: false,
            cfg: undefined,
            craft: undefined,      // the last XP from cooking or crafting: { skill, from, xp }
            seen: undefined,       // the crafting screen that's been looked at
            times: xpboost_times,  // for other mods: how many times the normal XP?
        };
    }
    return global.__xpboost;
}
function xpboost_register_callbacks() {
    var _rt = xpboost_rt();
    if (_rt.registered) { return; }
    _rt.registered = true;
    mmapi_filter("player.xp_delta", xpboost_xp);
    mmapi_register(xpboost_tick);
}

// Settings live in mod_data/xpboost/xpboost.json
// times: how many times the normal XP, from 1 to 10
function xpboost_cfg() {
    var _rt = xpboost_rt();
    if (_rt.cfg != undefined) { return _rt.cfg; }
    var _src = mmapi_config_read_valid(XPBOOST_NAME, 1), _t = _src[$ "times"];
    _rt.cfg = {
        on: mmapi_config_bool(_src, "on", true),
        times: is_real(_t) || is_int64(_t) ? clamp(_t, 1, 10) : 3,
    };
    mmapi_config_write(XPBOOST_NAME, 1, _rt.cfg);
    return _rt.cfg;
}
function xpboost_times() { return xpboost_cfg().on ? xpboost_cfg().times : 1; }

function xpboost_xp(_xp, _ctx) {
    var _t = xpboost_times();
    if (_t == 1 || !(_xp > 0)) { return undefined; }
    var _new = round(_xp * _t);
    if (is_int64(_xp)) { _new = int64(_new); }
    if (_ctx.silent) { xpboost_rt().craft = { skill: _ctx.skill, from: ARI.skill_xp[_ctx.skill], xp: _new }; }
    return _new;
}

// Cooking and crafting show a bar that fills up, and the game works that out before it gives the XP. So work it out
// again with the real amount, before the bar comes into view.
function xpboost_tick() {
    var _rt = xpboost_rt(), _c = _rt.craft;
    if (_c == undefined || !instance_exists(Game) || ARI == undefined) { return; }
    var _m = ANCHOR.get_menu(Menu.CraftingSequence);
    if (_m == undefined || _m == _rt.seen) { return; }
    _rt.seen = _m;
    _rt.craft = undefined;
    if (_m.skill_id != _c.skill || _m.eases.is_empty() || _m[$ "progress_bar"] != undefined) { return; }
    _m.eases = calculate_progress_ease_orders(skill_xp_to_level(_c.skill, _c.from), _c.from, _c.xp, 126, MAX_SKILL_LEVEL,
        function(_level, _skill) { return skill_level_cost(_skill, _level); },
        function(_level, _skill) { return skill_level_individual_cost(_skill, _level); },
        function() { return false; }, [_c.skill]);
}

mmapi_mod_declare(XPBOOST_NAME, XPBOOST_VERSION);
xpboost_register_callbacks();
