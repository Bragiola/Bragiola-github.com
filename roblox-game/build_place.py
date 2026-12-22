"""Assemble les scripts de src/ dans CristauxCelestes.rbxlx (à ouvrir dans Roblox Studio)."""
import pathlib
import xml.etree.ElementTree as ET

ROOT = pathlib.Path(__file__).parent
_ref = 0


def item(parent, cls, name, source=None, props=()):
    global _ref
    _ref += 1
    node = ET.SubElement(parent, "Item", {"class": cls, "referent": f"RBX{_ref}"})
    p = ET.SubElement(node, "Properties")
    ET.SubElement(p, "string", name="Name").text = name
    for kind, key, value in props:
        ET.SubElement(p, kind, name=key).text = value
    if source:
        ET.SubElement(p, "ProtectedString", name="Source").text = (ROOT / "src" / source).read_text("utf-8")
    return node


root = ET.Element("roblox", version="4")
item(root, "Workspace", "Workspace")
item(root, "Lighting", "Lighting", props=[("string", "TimeOfDay", "17:30:00"), ("float", "Brightness", "2")])
shared = item(item(root, "ReplicatedStorage", "ReplicatedStorage"), "Folder", "Shared")
item(shared, "ModuleScript", "Config", "shared/Config.luau")
server = item(item(root, "ServerScriptService", "ServerScriptService"), "Folder", "Server")
item(server, "ModuleScript", "MapBuilder", "server/MapBuilder.luau")
item(server, "Script", "Main", "server/Main.server.luau")
scripts = item(item(root, "StarterPlayer", "StarterPlayer"), "StarterPlayerScripts", "StarterPlayerScripts")
item(scripts, "LocalScript", "HUD", "client/HUD.client.luau")

ET.ElementTree(root).write(ROOT / "CristauxCelestes.rbxlx", encoding="utf-8", xml_declaration=False)
