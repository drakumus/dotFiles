"""The garnet in the middle of the panel's bottom rail, struck by the arriving bolt and left lit (Spear.qml, Slab.qml): the clock's own hour
diamond, cut out of its render and laid in the setting (panel3d/rim.py, RIM_PART=seat-boss), with a small red glow round it.
  GEM=diamond GEM_LIT=1 blender ... -P garnet.py -- crystal DIR 12;  the same with GEM_LIT=0;  then  seat.py DIR/corner-gem-lit.png DIR/corner-gem.png OUT.png"""
import subprocess, sys, numpy as np
lit, dark, out = sys.argv[1:4]; N = 408; K = 3; W, H = 72, 56; HW, HH = 7.6, 5.4          # the stone's half size on the rail, px


def rd(f): return np.frombuffer(subprocess.run(['ffmpeg', '-v', 'error', '-i', f, '-f', 'rawvideo', '-pix_fmt', 'rgba', '-'], capture_output=True, check=True).stdout, np.uint8).reshape(N, N, 4) / 255.0


d, l = rd(dark), rd(lit); m = (d[..., 0] > 2.0 * d[..., 1] + 0.03) & (d[..., 3] > 0.9); m[:, :60] = 0; m[:, -60:] = 0
ys, xs = np.where(m); x0, x1, y0, y1 = np.percentile(xs, 0.1), np.percentile(xs, 99.9), np.percentile(ys, 0.1), np.percentile(ys, 99.9)
fill = np.zeros((N, N))                                                    # its outline, without holes
for c in range(int(x0), int(x1) + 1):
    r = np.where(m[:, c])[0]
    if len(r) > 2: fill[int(np.percentile(r, 1)):int(np.percentile(r, 99)) + 1, c] = 1
SS = 4; yy, xx = np.mgrid[0:H * K * SS, 0:W * K * SS]; px = (xx + .5) / (K * SS) - W / 2; py = (yy + .5) / (K * SS) - H / 2
u = (px / HW + 1) / 2 * (x1 - x0) + x0; v = (py / HH + 1) / 2 * (y1 - y0) + y0; ok = (u > 0) & (u < N - 1) & (v > 0) & (v < N - 1); ui, vi = np.clip(u, 0, N - 1).astype(int), np.clip(v, 0, N - 1).astype(int)
a = fill[vi, ui] * ok; q = np.hypot(px / HW, (py - 0.6) / HH)
w = (0.13 + 0.50 * np.exp(-(q / 0.42) ** 2))[..., None]; c = np.clip(d[vi, ui, :3] * np.array([0.95, 0.75, 0.70]) * (1 - w) + l[vi, ui, :3] * np.array([0.92, 0.34, 0.22]) * w, 0, 1)      # an ember in a dark stone: the unlit garnet, with the lit one showing only deep in the middle
rr = np.hypot(px / 1.25, py); g = 0.24 * np.exp(-(rr / 6.5) ** 2); edge = np.clip((np.minimum(W / 2 - abs(px), H / 2 - abs(py))) / 8, 0, 1); g *= edge
halo = np.array([0.95, 0.13, 0.06]); A = a + (1 - a) * g * 0.72; rgb = c * a[..., None] + halo * (g * 0.72 * (1 - a))[..., None]
im = np.concatenate([rgb, A[..., None]], 2).reshape(H * K, SS, W * K, SS, 4).mean((1, 3)); im[..., :3] /= np.maximum(im[..., 3:], 1e-3)
subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'rawvideo', '-pix_fmt', 'rgba', '-s', f'{W*K}x{H*K}', '-i', '-', '-frames:v', '1', out], input=(np.clip(im, 0, 1) * 255 + .5).astype(np.uint8).tobytes(), check=True)
