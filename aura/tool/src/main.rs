//! inject IN.rbxl OUT.rbxl SERVER.luau CLIENT.luau energy beam haze spark ring
//! Adds (or replaces) the two aura scripts in an existing place, leaving everything else as is.
use rbx_dom_weak::{InstanceBuilder, WeakDom, types::{Ref, Variant}};
use std::{collections::BTreeMap, env, fs, io::BufReader};

fn counts(d: &WeakDom) -> BTreeMap<String, usize> {
    let mut m = BTreeMap::new();
    for i in d.descendants() { *m.entry(i.class.to_string()).or_insert(0) += 1; }
    m
}
fn child(d: &WeakDom, p: Ref, class: &str) -> Option<Ref> {
    d.get_by_ref(p).unwrap().children().iter().copied().find(|r| d.get_by_ref(*r).unwrap().class == class)
}
fn ensure(d: &mut WeakDom, p: Ref, class: &str) -> Ref {
    child(d, p, class).unwrap_or_else(|| d.insert(p, InstanceBuilder::new(class).with_name(class)))
}
fn put(d: &mut WeakDom, p: Ref, class: &str, name: &str, src: String) {
    let old: Vec<Ref> = d.get_by_ref(p).unwrap().children().iter().copied()
        .filter(|r| d.get_by_ref(*r).unwrap().name == name).collect();
    for r in old { d.destroy(r); }
    d.insert(p, InstanceBuilder::new(class).with_name(name).with_property("Source", Variant::String(src)));
}
fn main() -> Result<(), Box<dyn std::error::Error>> {
    let a: Vec<String> = env::args().collect();
    let raw = fs::read(&a[1])?;
    let mut d = if raw.starts_with(b"<roblox!") { rbx_binary::from_reader(&raw[..])? }
        else { rbx_xml::from_reader_default(BufReader::new(&raw[..]))? };
    let before = counts(&d);
    let server = fs::read_to_string(&a[3])?;
    let mut client = fs::read_to_string(&a[4])?;
    for (k, id) in ["ENERGY", "BEAM", "HAZE", "SPARK", "RING"].iter().zip(&a[5..10]) {
        id.parse::<u64>()?;
        client = client.replace(&format!("__{k}__"), id);
    }
    let lua = mlua::Lua::new();
    lua.load(&server).set_name("AuraServer").into_function()?;
    lua.load(&client).set_name("AuraClient").into_function()?;
    let root = d.root_ref();
    let sss = ensure(&mut d, root, "ServerScriptService");
    put(&mut d, sss, "Script", "AuraServer", server);
    let sp = ensure(&mut d, root, "StarterPlayer");
    let sps = ensure(&mut d, sp, "StarterPlayerScripts");
    put(&mut d, sps, "LocalScript", "AuraClient", client);
    let kids = d.root().children().to_vec();
    rbx_binary::to_writer(fs::File::create(&a[2])?, &d, &kids)?;
    let after = counts(&rbx_binary::from_reader(BufReader::new(fs::File::open(&a[2])?))?);
    println!("before: {before:?}\nchanges:");
    for k in before.keys().chain(after.keys()).collect::<std::collections::BTreeSet<_>>() {
        let (b, c) = (before.get(k).unwrap_or(&0), after.get(k).unwrap_or(&0));
        if b != c { println!("  {k}: {b} -> {c}"); }
    }
    for k in ["EditableImage","EditableMesh","PartOperation","UnionOperation","NegateOperation","IntersectOperation","SurfaceAppearance","WrapLayer","WrapTarget"] {
        if let Some(n) = before.get(k) { println!("WARNING: {n} {k} (not updated by Open Cloud publishing)"); }
    }
    Ok(())
}
