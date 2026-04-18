# Architecture

## Rendering Pipeline

```
Game (D3D8 API calls)
    │
    ▼
d3d8.dll (d3d8to9 proxy DLL)
   - Sits next to game.exe
   - Intercepts IDirect3D8, IDirect3DDevice8, etc.
   - Translates all D3D8 structs/constants to D3D9 equivalents
   - Converts D3DFMT_* → D3DFORMAT, D3DPT_* → D3DPRIMITIVETYPE, etc.
    │
    ▼
Wine's d3d9.dll
   - Wine's mature D3D9→wined3d translation
   - Much better tested than Wine's D3D8 path
    │
    ▼
wined3d
   - Translates D3D9 calls → OpenGL
   - Handles state tracking, shaders, swap chains
    │
    ▼
Mesa / llvmpipe (when LIBGL_ALWAYS_SOFTWARE=1)
   - Software OpenGL 4.5 implementation
   - Runs entirely on CPU via LLVM JIT
   - Full GLSL support, FBOs, VBOs, etc.
    │
    ▼
X11 Display (Xvfb or real display)
```

## Why This Works When Native D3D8 Fails

Wine's built-in D3D8 path goes D3D8→wined3d→GL. This path has known bugs:
- Device creation fails even when wined3d internally succeeds
- Back buffer format negotiation differs between D3D8 and D3D9
- The 16-bit format (D3DFMT_R5G6B5) handling is broken
- The error is thrown AFTER wined3d creates the device successfully

By routing through d3d8to9, we use Wine's D3D9 path which:
- Has much wider testing (many more D3D9 games than D3D8)
- Correctly handles format negotiation
- Properly supports software vertex processing with llvmpipe

## Key Translation Points (d3d8→d3d9)

| D3D8 | D3D9 | Notes |
|------|------|-------|
| IDirect3D8 | IDirect3D9 | Factory object |
| IDirect3DDevice8 | IDirect3DDevice9 | Device |
| D3DFMT_R5G6B5 | D3DFMT_R5G6B5 | 16-bit back buffer |
| D3DCREATE_HARDWARE_VERTEXPROCESSING | Passed through | Falls back to SW in wined3d |
| D3DSURFACE_DESC | D3DSURFACE_DESC | Minor struct differences |
| D3DPRESENT_PARAMETERS | D3DPRESENT_PARAMETERS | +FullScreen_RefreshRateInHz, +PresentationInterval |
| SetRenderTarget (single) | SetRenderTarget (0,NULL) | D3D8 allows NULL depth, D3D9 requires explicit |

## Performance Characteristics

llvmpipe rendering speed depends on:
- **Triangle throughput**: ~10-50M tris/sec (CPU-bound)
- **Fill rate**: ~200-800M pixels/sec (memory-bound)
- **Shader complexity**: Simple fixed-function → fast; complex shaders → very slow

For D3D8 games (fixed-function pipeline, low poly counts), this is usually sufficient.