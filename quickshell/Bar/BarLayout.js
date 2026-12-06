// Widths are logical pixels. The caller measures the actual clock, workspace
// row, indicators and title. The two outer bar margins are already excluded.
function fit(input) {
    const gap = input.gap;
    const room = input.width - 2 * gap - input.leftMinimum;
    let trayCount = input.trayCount;
    let statusCount = input.statusWidths.length;
    let rightWidth = input.rightMinimum;
    for (const width of input.statusWidths)
        rightWidth += width + input.statusGap;
    if (trayCount)
        rightWidth += trayCount * input.trayWidth + (trayCount - 1) * input.trayGap + input.trayDecoration;

    const mediaVisible = input.media > 0 && rightWidth + input.workspace + gap + input.media <= room;
    if (rightWidth + input.workspace > room && (trayCount || statusCount)) {
        rightWidth += input.overflowWidth + input.statusGap;
        while (trayCount && rightWidth + input.workspace > room) {
            trayCount--;
            rightWidth -= input.trayWidth + (trayCount ? input.trayGap : input.trayDecoration);
        }
        while (statusCount && rightWidth + input.workspace > room) {
            statusCount--;
            rightWidth -= input.statusWidths[statusCount] + input.statusGap;
        }
    }

    const workspaceWidth = Math.max(0, Math.min(input.workspace, room - rightWidth));
    const centerWidth = workspaceWidth + (mediaVisible ? gap + input.media : 0);
    const titleWidth = Math.max(0, Math.min(input.title, room - rightWidth - centerWidth));
    return {leftWidth: input.leftMinimum + titleWidth, rightWidth, centerWidth,
            workspaceWidth, mediaVisible, trayCount, statusCount};
}
