"""Bake the winter clothing patterns and adult head meshes. Dimensions in metres."""

from math import sin, cos, pi, exp, sqrt, tau
from pathlib import Path
import struct
import sys
import numpy as np
from PIL import Image

source = Path(sys.argv[1])
output = open(source / "people.bin", "wb")
vertices, faces = [], []


# Dye slots: literal, coat, scarf, hat, hair, trousers, boots, skin, trim.
def vertex(x, y, z, color, slot, material):
    vertices.append((x, y, z, *color, slot, material))
    return len(vertices) - 1


def quad(a, b, c, d):
    faces.extend([(a, b, c), (a, c, d)])


def finish(name):
    if not vertices:
        return
    a = np.array(vertices, dtype="<f4")
    idx = np.array(faces, dtype="<i4")
    pts = a[idx, :3]
    n = np.cross(pts[:, 2] - pts[:, 0], pts[:, 1] - pts[:, 0])
    norms = np.zeros_like(a[:, :3])
    for i in range(3):
        np.add.at(norms, idx[:, i], n)
    norms /= np.maximum(np.linalg.norm(norms, axis=1)[:, None], 1e-12)
    output.write(struct.pack("<32sII", name.encode(), len(a), idx.size))
    for data in (a[:, :3], norms, np.clip(a[:, 3:6], 0, 1), a[:, 6:], idx):
        output.write(data.tobytes())
    vertices.clear()
    faces.clear()


def rgb(hexcode):
    return np.array(bytes_to_rgb(hexcode)) / 255


def bytes_to_rgb(s):
    return list(bytes.fromhex(s))


# Closed horizontal tailoring sections: height, half-width, half-depth,
# lateral and sagittal offsets, local shading. Each fold follows its own bias.
def cut(rows, slot=1, mat=1, n=20, wave=0, tint="ffffff", power=1, warp=None):
    base = rgb(tint)
    last = []
    for j, row in enumerate(rows):
        y, w, d, x, z, shade = list(row) + [0, 0, 1][len(row) - 3 :]
        ring = []
        for i in range(n):
            t = tau * i / n
            fold = sin(t * 5 + y * 8) + 0.45 * sin(t * 9 - y * 21)
            k = 1 + wave * fold

            def curve(u):
                return np.sign(u) * abs(u) ** power

            X, Y, Z = (
                x + w * k * curve(sin(t)),
                y + wave * 0.24 * sin(t * 3 + 2 * y),
                z - d * k * curve(cos(t)),
            )
            if warp:
                X, Y, Z = warp(X, Y, Z, t, j)
            ring.append(
                vertex(X, Y, Z, base * shade * (1 + wave * fold * 1.8), slot, mat)
            )
        if last:
            for i in range(n):
                quad(last[i - 1], last[i], ring[i], ring[i - 1])
        else:
            for i in range(1, n - 1):
                faces.append((ring[0], ring[i + 1], ring[i]))
        last = ring
    for i in range(1, n - 1):
        faces.append((last[0], last[i], last[i + 1]))


def band(x, y, z, w, h, d, slot=0, mat=1, tint="ffffff", slope=0, shade=1, n=12):
    cut(
        [
            (y - h, w * 0.86, d * 0.74, x, z, 0.65 * shade),
            (y, w, d, x, z, shade),
            (y + h, w * 0.9, d * 0.84, x, z, 0.88 * shade),
        ],
        slot,
        mat,
        n,
        tint=tint,
        power=0.65,
        warp=lambda X, Y, Z, t, j: (X, Y + (X - x) * slope, Z),
    )


def button(x, y, z, r):
    band(x, y, z, r, r, 0.006, 0, 6, "bba987", n=8)
    band(x, y, z - 0.005, r * 0.68, r * 0.7, 0.003, 0, 6, "493e32", n=8)


# Face topology and age targets from MakeHuman hm08. Keep head and neck only.
v = []
groups = {}
g = None
for l in open(source / "base.obj"):
    a = l.split()
    if not a:
        continue
    if a[0] == "v":
        v.append(list(map(float, a[1:])))
    if a[0] == "g":
        g = groups.setdefault(a[1], [])
    if a[0] == "f":
        g.append([int(x.split("/")[0]) - 1 for x in a[1:]])


def target(name):
    p = np.array(v)
    for l in open(source / ("caucasian-" + name + ".target")):
        if not l.startswith("#"):
            i, *d = l.split()
            p[int(i)] += np.array(d, float)
    return p


def head(female, age):
    gender = "female" if female else "male"
    mix = [0.04, 0.47, 0.96][age]
    coords = (1 - mix) * target(gender + "-young") + mix * target(gender + "-old")
    eye = coords[groups["joint-l-eye"]].mean((0, 1))
    coords -= [0, *eye[1:]]
    width = 0.111 if female else 0.119
    height = 0.114 if female else 0.121

    def xyz(x, y, z):
        return x * width * (1 + 0.044 * age), 0.105 + y * height, -0.078 - z * 0.116

    remap = {}
    for indices in groups["body"]:
        if min(coords[indices, 1]) < -1.43:
            continue
        for i in indices:
            if i in remap:
                continue
            x, y, z = coords[i]
            a = abs(x)

            def gauss(X, Y, s, t):
                return exp(-(((a - X) / s) ** 2) - ((y - Y) / t) ** 2)

            skin = rgb("ffebd9")
            if z > -0.12:
                skin -= np.array([0.012, 0.125, 0.081]) * gauss(0.39, -0.30, 0.27, 0.21)
                skin *= (
                    1
                    - 0.31 * gauss(0.30, 0.015, 0.246, 0.125)
                    - 0.29 * gauss(0.095, -0.5, 0.13, 0.05)
                )
                skin -= np.array([0.01, 0.12, 0.1]) * gauss(0, -0.40, 0.14, 0.1)
                lip = gauss(0, -0.718, 0.224, 0.097)
                skin -= np.array([0.12, 0.44, 0.39]) * lip * (1.23 if female else 1)
                skin *= 1 - 0.55 * gauss(0, -0.721, 0.24, 0.025)
                if not female:
                    skin *= 1 - 0.19 * gauss(0.22, -0.87, 0.39, 0.28)
                skin *= 1 - 0.1 * age * gauss(0.32, -0.108, 0.174, 0.038)
            skin *= 1 - 0.17 * max(0, -y - 0.53) - 0.13 * max(0, -z)
            remap[i] = vertex(*xyz(x, y, z), skin, 7, 0)
        quad(*(remap[i] for i in indices))
    for side in [-1, 1]:
        # Convex cornea, limbus, iris, pupil and catchlight.
        prev = []
        for radius, col in [
            (0.001, "18130f"),
            (0.008, "18130f"),
            (0.026, "171413"),
            (0.031, "745446"),
            (0.047, "594236"),
            (0.055, "2d2420"),
            (0.059, "c9bcb2"),
            (0.105, "ae9b8e"),
            (0.165, "775347"),
        ]:
            loop = []
            for i in range(20):
                t = tau * i / 20
                x, y = radius * cos(t), radius * sin(t)
                z = sqrt(max(0.0001, 0.177**2 - radius**2)) - 0.013
                color = rgb(col)
                if (x + 0.015) ** 2 + (y - 0.021) ** 2 < 0.00009:
                    color = rgb("f9f5e2")
                loop.append(vertex(*xyz(eye[0] * side + x, y - 0.023, z), color, 0, 7))
            if prev:
                for i in range(20):
                    quad(prev[i - 1], prev[i], loop[i], loop[i - 1])
            prev = loop
        # Arched, tapered brow following the supraorbital ridge.
        last = []
        for j in range(17):
            k = j / 16
            x = 0.118 + k * 0.398
            y = 0.132 + 0.059 * sin(k * pi) - k * 0.029 + (0.024 if female else 0)
            row = []
            for h in [-1, 0, 1]:
                b = y + h * (0.018 if female else 0.026) * (1 - k**3)
                diff = coords - [side * x, b, 0]
                near = np.argsort(diff[:, 0] ** 2 + diff[:, 1] ** 2)
                z = max(coords[near[:6], 2]) + 0.006
                row.append(
                    vertex(
                        *xyz(side * x, b, z),
                        rgb("ad9283") * (0.68 + 0.2 * sin(j * 2)),
                        4,
                        3
                    )
                )
            if last:
                for i in (0, 1):
                    quad(last[i], last[i + 1], row[i + 1], row[i])
            last = row
    finish("head%d%d" % (female, age))
    if not female:
        # Paired moustache with tapered ends following the upper lip.
        for side in (-1, 1):
            last = []
            for j in range(16):
                k = j / 15
                x = 0.003 + k * 0.304
                y = -0.60 - 0.047 * k - 0.13 * k**3
                row = []
                for h in [-1, 0, 1]:
                    b = y + h * 0.061 * (1 - 0.76 * k**4)
                    dist = (coords[:, 0] - side * x) ** 2 + (coords[:, 1] - b) ** 2
                    z = max(coords[np.argsort(dist)[:5], 2]) + 0.018 - 0.008 * abs(h)
                    row.append(
                        vertex(
                            *xyz(side * x, b, z),
                            rgb("bfac99") * (0.78 + 0.17 * cos(j * 2)),
                            4,
                            3
                        )
                    )
                if last:
                    for i in (0, 1):
                        quad(last[i], last[i + 1], row[i + 1], row[i])
                last = row
        finish("moustache%d" % age)


for female in range(2):
    for age in range(3):
        head(female, age)

# Locks taper individually below the ears. Crown follows the swept hairline.
for style in range(3):
    long = style > 0

    def hairline(x, y, z, t, j):
        k = (cos(t) + 1) * 0.5
        swept = 0.013 * sin(t * 3 + 0.4) + 0.007 * sin(t * 6)
        return x + 0.007 * j / 5, y - (0.14 * (1 - k**3) + swept) * (1 - j / 5) ** 2, z

    cut(
        [
            (0.173, 0.093, 0.12, 0, 0.002),
            (0.198, 0.1, 0.129),
            (0.233, 0.088, 0.109),
            (0.248, 0.073, 0.095),
            (0.254, 0.053, 0.072),
            (0.257, 0.019, 0.03),
        ],
        4,
        3,
        40,
        0.012,
        warp=hairline,
    )
    for side in [-1, 1]:
        for i in range(9):
            t = i * 0.292 + 0.806
            x = side * 0.084 * sin(t)
            z = -0.106 * cos(t)
            y = (
                (0.113 if i < 3 else 0.044)
                if not long
                else (-0.017 if style == 1 else -0.076) + 0.019 * sin(i * 8)
            )
            if i == 0:
                y += 0.022
            if i < 4 and not long:
                z += 0.036
            cut(
                [
                    (y, 0.004, 0.007, x * 1.08, z + 0.012, 0.58),
                    (y + 0.025, 0.014, 0.021, x * 1.17, z),
                    (0.114, 0.018, 0.03, x * 1.09, z),
                    (0.166, 0.021, 0.028, x, z),
                    (0.201, 0.018, 0.022, x * 0.89, z * 0.92),
                    (0.226, 0.009, 0.014, x * 0.68, z * 0.79),
                ],
                4,
                3,
                9,
                0.014,
            )
    finish("hair%d" % style)

for style in range(3):
    if style == 0:  # knit
        cut(
            [
                (0.16, 0.101, 0.126),
                (0.201, 0.106, 0.131),
                (0.24, 0.096, 0.113),
                (0.268, 0.074, 0.092),
                (0.282, 0.032, 0.051),
            ],
            3,
            4,
            32,
            0.016,
        )
        cut(
            [
                (0.151, 0.102, 0.127),
                (0.158, 0.111, 0.136),
                (0.197, 0.11, 0.135),
                (0.205, 0.102, 0.13),
            ],
            3,
            4,
            36,
            0.01,
        )
        cut([(0.166, 0.112, 0.138), (0.173, 0.112, 0.138)], 2, 4, 36)
    else:
        cut(
            [
                (0.148, 0.109, 0.131),
                (0.161, 0.127, 0.15),
                (0.225, 0.132, 0.153),
                (0.254, 0.123, 0.142),
                (0.269, 0.09, 0.11),
            ],
            3,
            2,
            36,
            0.029,
        )
        if style == 2:
            for s in [-1, 1]:
                cut(
                    [
                        (0.036, 0.022, 0.043, s * 0.101, 0),
                        (0.064, 0.031, 0.064, s * 0.104, 0),
                        (0.143, 0.036, 0.092, s * 0.1, 0.018),
                        (0.21, 0.032, 0.1, s * 0.096, 0.013),
                    ],
                    3,
                    2,
                    16,
                    0.021,
                )
            band(0, 0.20, -0.134, 0.104, 0.052, 0.034, 3, 2, tint="cebcaa")
        else:
            cut(
                [
                    (0.139, 0.116, 0.142),
                    (0.151, 0.132, 0.156),
                    (0.208, 0.134, 0.155),
                    (0.22, 0.127, 0.147),
                ],
                3,
                2,
                36,
                0.035,
            )
    finish("hat%d" % style)

# Wool overcoat, sheepskin, leather blouson, padded parka.
for style in range(4):
    mat = [1, 1, 5, 8][style]
    hem = [-0.406, -0.235, -0.096, -0.17][style]
    shear = style == 1
    padded = style == 3
    rows = [
        (
            hem,
            0.292 if style == 0 else 0.247,
            0.222 if style == 0 else 0.184,
            0,
            0,
            0.68,
        ),
        (hem + 0.017, 0.292 if style == 0 else 0.253, 0.223 if style == 0 else 0.192),
        (-0.068, 0.245, 0.185),
        (0.011, 0.237, 0.178),
        (0.051, 0.225, 0.172, 0, 0, 0.83),
        (0.104, 0.226, 0.173),
        (0.21, 0.242, 0.18),
        (0.31, 0.252, 0.184),
        (0.399, 0.264, 0.164),
        (0.454, 0.249, 0.144),
        (0.485, 0.193, 0.121),
        (0.51, 0.102, 0.092),
    ]
    if padded:
        rows = []
        for i in range(5):
            y = hem + i * 0.124
            r = 0.257 + 0.007 * cos(i * 1.6)
            rows.extend(
                [
                    (y, r - 0.014, 0.175, 0, 0, 0.58),
                    (y + 0.022, r, 0.192),
                    (y + 0.067, r + 0.006, 0.2),
                    (y + 0.108, r, 0.193, 0, 0, 0.91),
                ]
            )
        rows.extend([(0.455, 0.254, 0.165), (0.49, 0.19, 0.136), (0.51, 0.115, 0.104)])

    def drape(x, y, z, t, j):
        return (
            x,
            y + 0.008 * cos(2 * t + j * 0.86),
            z - 0.012 * sin(t * 10 + y * 2) * max(0, -y * 2),
        )

    if style == 0:
        rows = [
            (y, w * (0.927 if 0.01 < y < 0.22 else 1), d, *r) for y, w, d, *r in rows
        ]
    cut(rows, 1, mat, 32, 0.015, power=0.85, warp=drape)
    # Placket faces and back seam follow the changing depth.
    for s in [-1, 1]:
        for i, row in enumerate(rows):
            y, w, d = row[:3]
            z = -d - 0.004 if s < 0 else d + 0.002
            width = 0.035 if s < 0 else 0.004
            if i:
                y0, w0, d0 = rows[i - 1][:3]
                cut(
                    [(y0, width, 0.014, 0, s * (d0 + 0.003)), (y, width, 0.014, 0, z)],
                    8 if shear and s < 0 else 1,
                    2 if shear else mat,
                    8,
                    tint="d6d2cc",
                    power=0.58,
                )
    for y in np.arange(max(hem + 0.09, -0.183), 0.39, 0.095):
        d = np.interp(y, [a[0] for a in rows], [a[2] for a in rows])
        button(-0.009, y, -d - 0.019, 0.011)
    for s in [-1, 1]:
        # Turned lapels and bound diagonal pockets.
        cut(
            [
                (0.248, 0.008, 0.009, s * 0.058, -0.203),
                (0.324, 0.048, 0.023, s * 0.094, -0.191),
                (0.411, 0.065, 0.036, s * 0.14, -0.153),
                (0.463, 0.061, 0.047, s * 0.133, -0.108),
                (0.5, 0.042, 0.049, s * 0.104, -0.081),
            ],
            8 if shear else 1,
            2 if shear else mat,
            12,
            0.01,
            tint="ded9d1",
        )
        for sign in [-1, 1]:
            cut(
                [
                    (0.019, 0.011, 0.014, s * 0.145, -0.157, 0.51),
                    (0.04, 0.016, 0.019, s * 0.15, -0.154),
                    (0.145, 0.015, 0.016, s * 0.197, -0.124),
                    (0.15, 0.008, 0.013, s * 0.198, -0.116),
                ],
                1,
                mat,
                8,
                tint="a59d92" if sign < 0 else "ffffff",
                warp=lambda x, y, z, t, j: (x + sign * s * 0.013, y, z + sign * 0.011),
            )
    if shear:
        cut(
            [
                (hem - 0.008, 0.251, 0.191),
                (hem + 0.009, 0.261, 0.2),
                (hem + 0.04, 0.258, 0.196),
            ],
            8,
            2,
            30,
            0.014,
            power=0.85,
        )
    if style == 0:
        cut(
            [
                (0.077, 0.216, 0.178),
                (0.085, 0.218, 0.181),
                (0.121, 0.218, 0.181),
                (0.13, 0.215, 0.175),
            ],
            1,
            1,
            32,
            0.006,
            power=0.85,
            tint="cdc6bd",
        )
        band(0, 0.103, -0.199, 0.043, 0.021, 0.009, 0, 6, "978162")
        band(0, 0.103, -0.207, 0.035, 0.015, 0.006, 1)
    if style == 2:
        cut(
            [(hem - 0.003, 0.238, 0.183), (hem + 0.045, 0.252, 0.192)],
            1,
            4,
            28,
            tint="bcb6ab",
        )
    # Neck and overlapping scarf folds.
    cut([(0.418, 0.081, 0.083), (0.515, 0.078, 0.079), (0.594, 0.068, 0.076)], 7, 0)
    for i in range(3):
        h = 0.427 + i * 0.030
        cut(
            [
                (h, 0.136, 0.143, 0, -0.021, 0.58),
                (h + 0.027, 0.146, 0.151, 0, -0.021),
                (h + 0.047, 0.134, 0.141, 0, -0.021),
            ],
            2,
            4,
            24,
            0.014,
            warp=lambda x, y, z, t, j: (
                x,
                y + sin(t + i) * 0.018 + 0.025 * (1 - cos(t)),
                z,
            ),
        )
    if style in (0, 3):
        cut(
            [
                (0.175, 0.044, 0.014, -0.091, -0.208),
                (0.21, 0.046, 0.015, -0.096, -0.208),
                (0.35, 0.048, 0.023, -0.075, -0.193),
                (0.462, 0.06, 0.022, -0.052, -0.17),
            ],
            2,
            4,
            12,
            0.018,
            power=0.6,
        )
        for i in range(9):
            x = -0.13 + i * 0.01
            cut(
                [
                    (0.14 + 0.009 * sin(i), 0.003, 0.003, x, -0.207),
                    (0.18, 0.005, 0.005, x, -0.207),
                ],
                2,
                4,
                5,
            )
    finish("coat%d" % style)
    for s in [-1, 1]:
        # Sleeves overlap the pivot at elbow and shoulder.
        rows = [
            (-0.365, 0.07, 0.073),
            (-0.321, 0.093, 0.097),
            (-0.29, 0.089, 0.093),
            (-0.272, 0.081, 0.087, 0, 0, 0.67),
            (-0.248, 0.098, 0.098),
            (-0.141, 0.101, 0.112),
            (-0.048, 0.11, 0.12),
            (0.013, 0.111, 0.115, -s * 0.016, 0),
            (0.041, 0.082, 0.081, -s * 0.035, 0),
            (0.067, 0.041, 0.051, -s * 0.059, 0),
        ]
        if padded:
            rows[5:6] = [
                (-0.176, 0.114, 0.121),
                (-0.153, 0.099, 0.103, 0, 0, 0.6),
                (-0.128, 0.115, 0.119),
            ]
        cut(rows, 1, mat, 16, 0.026)
        finish("arm%d_%d" % (style, s))
    cut(
        [
            (-0.29, 0.067, 0.072),
            (-0.26, 0.078, 0.081),
            (-0.232, 0.09, 0.096),
            (-0.205, 0.081, 0.087, 0, 0, 0.61),
            (-0.17, 0.095, 0.095),
            (-0.092, 0.097, 0.103),
            (-0.045, 0.089, 0.09, 0, 0, 0.73),
            (-0.019, 0.094, 0.099),
            (0.033, 0.076, 0.074),
            (0.054, 0.054, 0.06),
        ],
        1,
        mat,
        16,
        0.033,
    )
    cut(
        [
            (-0.296, 0.07, 0.078),
            (-0.285, 0.082, 0.084),
            (-0.236, 0.086, 0.087),
            (-0.232, 0.081, 0.082),
        ],
        8 if shear else 1,
        2 if shear else 4,
        18,
        0.01,
        tint="d4cabc",
    )
    finish("sleeve%d" % style)

for s in [-1, 1]:
    cut(
        [
            (-0.39, 0.031, 0.042),
            (-0.355, 0.041, 0.053),
            (-0.312, 0.036, 0.051),
            (-0.269, 0.038, 0.045),
        ],
        6,
        5,
        12,
    )
    for i in range(4):
        z = i * 0.024 - 0.035
        cut(
            [
                (-0.432 + 0.008 * abs(i - 1), 0.008, 0.009, -s * 0.026, z),
                (-0.407, 0.015, 0.013, -s * 0.014, z),
                (-0.383, 0.017, 0.014, 0, z),
                (-0.36, 0.017, 0.014, 0, z),
            ],
            6,
            5,
            8,
        )
    cut(
        [
            (-0.384, 0.009, 0.008, -s * 0.041, -0.047),
            (-0.361, 0.019, 0.017, -s * 0.042, -0.045),
            (-0.323, 0.02, 0.018, -s * 0.025, -0.032),
        ],
        6,
        5,
        9,
    )
    finish("glove%d" % s)
cut(
    [
        (-0.492, 0.057, 0.068),
        (-0.446, 0.084, 0.093),
        (-0.405, 0.097, 0.106),
        (-0.372, 0.095, 0.098, 0, 0, 0.75),
        (-0.344, 0.098, 0.106),
        (-0.23, 0.105, 0.119),
        (-0.09, 0.119, 0.14),
        (0.066, 0.117, 0.13),
    ],
    5,
    1,
    16,
    0.022,
)
finish("thigh")
for boot in [0, 1]:
    pant = [
        (-0.371, 0.087, 0.082),
        (-0.34, 0.092, 0.099),
        (-0.313, 0.076, 0.084, 0, 0, 0.72),
        (-0.296, 0.094, 0.096),
        (-0.206, 0.084, 0.095),
        (-0.119, 0.094, 0.104),
        (-0.08, 0.087, 0.088, 0, 0, 0.67),
        (-0.051, 0.093, 0.102),
        (0.032, 0.082, 0.093),
    ]
    top = -0.128 if boot else -0.31
    cut(
        [(top - 0.015, 0.076, 0.079)] + [r for r in pant if r[0] > top], 5, 1, 16, 0.021
    )
    cut(
        [
            (-0.458, 0.07, 0.073),
            (-0.402, 0.079, 0.081),
            (-0.367, 0.085, 0.087),
            (-0.346, 0.082, 0.085),
            (top - 0.021, 0.102, 0.112),
            (top, 0.104, 0.114),
        ],
        6,
        5,
        16,
        0.018,
    )
    cut(
        [(top - 0.038, 0.105, 0.111), (top - 0.01, 0.111, 0.119), (top, 0.105, 0.114)],
        6,
        5,
        16,
        tint="c4ad91",
    )
    finish("shin%d" % boot)
    cut(
        [
            (-0.099, 0.073, 0.146, 0, -0.068),
            (-0.087, 0.081, 0.156, 0, -0.068),
            (-0.064, 0.08, 0.157, 0, -0.068),
        ],
        0,
        5,
        24,
        tint="211e1b",
        power=0.75,
    )
    cut(
        [
            (-0.068, 0.079, 0.156, 0, -0.068),
            (-0.035, 0.078, 0.149, 0, -0.065),
            (-0.014, 0.07, 0.125, 0, -0.05),
            (0.017, 0.069, 0.094, 0, -0.018),
            (0.08, 0.07, 0.076),
        ],
        6,
        5,
        24,
        power=0.76,
    )
    if not boot:
        for i in range(4):
            band(
                0,
                0.015 * i,
                -0.14 + 0.014 * i,
                0.044,
                0.004,
                0.005,
                0,
                1,
                "76614b",
                0.12 * (-1) ** i,
            )
    finish("shoe%d" % boot)

# Occupational details use the same material channels.
cut(
    [
        (0.06, 0.227, 0.215),
        (0.088, 0.246, 0.224),
        (0.29, 0.25, 0.223),
        (0.38, 0.231, 0.212),
        (0.424, 0.186, 0.201),
    ],
    0,
    1,
    24,
    tint="282d32",
    power=0.78,
)
for x in [-0.13, 0, 0.13]:
    cut(
        [
            (0.106, 0.053, 0.012, x, -0.215),
            (0.126, 0.057, 0.026, x, -0.22),
            (0.233, 0.055, 0.026, x, -0.22),
            (0.249, 0.054, 0.014, x, -0.221),
        ],
        0,
        1,
        12,
        tint="404442",
        power=0.54,
    )
    band(x, 0.224, -0.244, 0.056, 0.022, 0.007, 0, 1, "343637")
    button(x, 0.215, -0.251, 0.007)
for side in [-1, 1]:
    cut(
        [
            (0.325, 0.041, 0.224, side * 0.157, 0),
            (0.422, 0.041, 0.185, side * 0.157, 0),
            (0.485, 0.043, 0.129, side * 0.157, 0),
            (0.505, 0.042, 0.102, side * 0.157, 0),
        ],
        0,
        1,
        14,
        tint="34383d",
        power=0.78,
    )
finish("vest")
cut(
    [
        (-0.261, 0.207, 0.013, 0, -0.208),
        (0.032, 0.213, 0.02, 0, -0.193),
        (0.251, 0.171, 0.023, 0, -0.188),
        (0.399, 0.158, 0.021, 0, -0.18),
    ],
    8,
    1,
    18,
    0.013,
    power=0.53,
)
band(-0.08, 0.345, -0.207, 0.062, 0.029, 0.005, 0, 1, "e0d6be")
finish("apron")
for y in [0.03, 0.242]:
    cut(
        [(y, 0.271, 0.208), (y + 0.037, 0.271, 0.207)],
        0,
        1,
        32,
        tint="c9ab5e",
        power=0.81,
    )
finish("stripes")
cut([(-1.04, 0.012, 0.012), (0.28, 0.014, 0.014)], 0, 1, 8, tint="906649")
cut(
    [(-1.12, 0.185, 0.065), (-1, 0.167, 0.046), (-0.968, 0.13, 0.035)],
    0,
    1,
    12,
    0.02,
    "684b32",
    0.56,
)
finish("broom")
# Single far mesh with baked leg, hat and face tones. Coat tinted per instance.
cut([(0.745, 0.24, 0.17), (1.41, 0.263, 0.16), (1.546, 0.12, 0.11)], 1, 1, 8)
for s in [-1, 1]:
    cut(
        [(0, 0.079, 0.13, s * 0.12, -0.025), (0.94, 0.108, 0.114, s * 0.12, 0)],
        0,
        1,
        6,
        tint="363740",
    )
    cut(
        [(0.759, 0.06, 0.07, s * 0.303, 0), (1.434, 0.093, 0.108, s * 0.26, 0)], 1, 1, 6
    )
cut([(1.501, 0.068, 0.086), (1.729, 0.101, 0.12)], 0, 0, 7, tint="c8997c")
cut([(1.72, 0.115, 0.127), (1.869, 0.098, 0.112)], 0, 2, 7, tint="332d2a")
finish("far")
output.close()

# Four tiles: wool, fleece, leather grain, rib-knit. Periodic boundaries.
rng = np.random.default_rng(1995)
y, x = np.mgrid[:128, :128]
noise = rng.normal(0, 1, x.shape)
a = np.sin(x * tau / 4) * np.cos(y * tau / 4)
wool = 128 + noise * 26 + a * 27
fur = 128 + noise * 37 + np.roll(noise, 1, 0) * 27 + np.roll(noise, 2, 0) * 17
grain = 128 + noise * 16
knit = 128 + noise * 16 + np.sin(x * tau / 8 + 0.6 * np.cos(y * tau / 6.4)) * 58
Image.fromarray(
    np.clip(np.block([[wool, fur], [grain, knit]]), 0, 255).astype("uint8")
).save("scenes/people/weave.png")
