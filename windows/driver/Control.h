#pragma once

// {3DF9DC1A-F7BD-44E1-A6E9-ED15F3CD4C91}
static const GUID SnugDisplayInterface =
    {0x3df9dc1a, 0xf7bd, 0x44e1, {0xa6, 0xe9, 0xed, 0x15, 0xf3, 0xcd, 0x4c, 0x91}};

constexpr ULONG SnugApplyMode = CTL_CODE(FILE_DEVICE_UNKNOWN, 0x800, METHOD_BUFFERED, FILE_WRITE_ACCESS);
constexpr ULONG SnugRemoveMonitor = CTL_CODE(FILE_DEVICE_UNKNOWN, 0x801, METHOD_BUFFERED, FILE_WRITE_ACCESS);

struct SnugMode
{
    UINT32 Version;
    UINT32 Width;
    UINT32 Height;
};

static_assert(sizeof(SnugMode) == 12);
