.pragma library

const classic = {
    barIslandHeight: 38, barMargin: 6, barExclusive: 53, barGap: 8,
    spaceXs: 4, spaceSm: 6, spaceMd: 10, spaceLg: 14, spaceXl: 20,
    radiusXs: 4, radiusSm: 7, radiusMd: 13, radiusLg: 15,
    shadowSm: 3, shadowMd: 4, shadowLg: 6
};
const compact = {
    barIslandHeight: 30, barMargin: 4, barExclusive: 41, barGap: 6,
    spaceXs: 3, spaceSm: 5, spaceMd: 8, spaceLg: 10, spaceXl: 14,
    radiusXs: 4, radiusSm: 5, radiusMd: 9, radiusLg: 11,
    shadowSm: 2, shadowMd: 2, shadowLg: 3
};
const lean = {
    barIslandHeight: 26, barMargin: 4, barExclusive: 36, barGap: 5,
    spaceXs: 3, spaceSm: 4, spaceMd: 6, spaceLg: 8, spaceXl: 12,
    radiusXs: 4, radiusSm: 5, radiusMd: 7, radiusLg: 9,
    shadowSm: 2, shadowMd: 2, shadowLg: 2
};

function valid(name) {
    return name === "classic" || name === "compact" || name === "lean";
}

function forLayout(name) {
    if (name === "compact") return compact;
    if (name === "lean") return lean;
    return classic;
}
