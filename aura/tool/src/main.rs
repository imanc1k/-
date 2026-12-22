//! inject IN OUT.rbxl Name.server.luau Name.client.luau ... KEY=assetid ...
//! Adds (or replaces) the given scripts in an existing place, leaving everything else as is.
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
    let (vars, files): (Vec<_>, Vec<_>) = a[3..].iter().partition(|x| x.contains('='));
    let lua = mlua::Lua::new();
    for f in files {
        if let Some(name) = std::path::Path::new(f).file_name().unwrap().to_str().unwrap().strip_suffix(".rbxm") {
            // model file: put its MeshParts, ungrouped, into a Folder in ReplicatedStorage
            let src = rbx_binary::from_reader(&fs::read(f)?[..])?;
            let root = d.root_ref();
            let p = ensure(&mut d, root, "ReplicatedStorage");
            let old: Vec<Ref> = d.get_by_ref(p).unwrap().children().iter().copied()
                .filter(|r| d.get_by_ref(*r).unwrap().name == name).collect();
            for r in old { d.destroy(r); }
            let folder = d.insert(p, InstanceBuilder::new("Folder").with_name(name));
            let meshes: Vec<Ref> = src.descendants().filter(|i| i.class == "MeshPart").map(|i| i.referent()).collect();
            for m in meshes {
                let r = src.clone_into_external(m, &mut d);
                d.transfer_within(r, folder);
            }
            continue;
        }
        let mut src = fs::read_to_string(f)?;
        for v in &vars {
            let (k, id) = v.split_once('=').unwrap();
            id.parse::<u64>()?;
            src = src.replace(&format!("__{k}__"), id);
        }
        if src.contains("rbxassetid://__") { return Err(format!("{f}: missing asset id").into()); }
        let file = std::path::Path::new(f).file_name().unwrap().to_str().unwrap();
        lua.load(&src).set_name(file).into_function()?; // syntax check
        let root = d.root_ref();
        if let Some(name) = file.strip_suffix(".server.luau") {
            let p = ensure(&mut d, root, "ServerScriptService");
            put(&mut d, p, "Script", name, src);
        } else if let Some(name) = file.strip_suffix(".client.luau") {
            let p = ensure(&mut d, root, "StarterPlayer");
            let p = ensure(&mut d, p, "StarterPlayerScripts");
            put(&mut d, p, "LocalScript", name, src);
        } else if let Some(name) = file.strip_suffix(".shared.luau") {
            let p = ensure(&mut d, root, "ReplicatedStorage");
            put(&mut d, p, "ModuleScript", name, src);
        } else { return Err(format!("{f}: expected .server.luau, .client.luau or .shared.luau").into()); }
    }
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
