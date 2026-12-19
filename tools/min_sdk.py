"""Raise the minimum SDK on a Godot debug template before APK export."""
import struct
import sys
from zipfile import ZipFile


def set_min_sdk(data, minimum):
    data = bytearray(data)
    offset = 8
    resources = ()
    changes = 0
    while offset < len(data):
        kind, header, size = struct.unpack_from("<HHI", data, offset)
        if size < 8 or offset + size > len(data):
            raise ValueError("Invalid Android XML chunk")
        if kind == 0x180:  # RES_XML_RESOURCE_MAP_TYPE
            resources = struct.unpack_from(f"<{(size-header)//4}I", data, offset+header)
        if kind == 0x102:  # RES_XML_START_ELEMENT_TYPE
            element = offset + header
            start, stride, count = struct.unpack_from("<HHH", data, element+8)
            for index in range(count):
                attr = element + start + index*stride
                name, = struct.unpack_from("<I", data, attr+4)
                if name < len(resources) and resources[name] == 0x0101020C:
                    if data[attr+15] != 0x10 or struct.unpack_from("<I",data,attr+16)[0] > minimum:
                        raise ValueError("Unsupported minSdkVersion")
                    struct.pack_into("<I", data, attr+16, minimum)
                    changes += 1
        offset += size
    if changes != 1:
        raise ValueError("Expected exactly one minSdkVersion")
    return data


if __name__ == "__main__":
    minimum = int(sys.argv[3]) if len(sys.argv) > 3 else 29
    with ZipFile(sys.argv[1]) as source, ZipFile(sys.argv[2], "w") as target:
        for entry in source.infolist():
            payload = source.read(entry)
            if entry.filename == "AndroidManifest.xml":
                payload = set_min_sdk(payload, minimum)
            target.writestr(entry, payload)
