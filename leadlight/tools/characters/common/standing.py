"""How a man moves who only stands there. Measured from the motion capture "Neutral_ID" of the 100STYLE dataset
by Ian Mason, Sebastian Starke and Taku Komura (CC BY 4.0, doi.org/10.5281/zenodo.8127870), frames 965 to 1505:
three breaths and a slow sway. Changed: its drift is taken out and it is fitted so that it loops."""
import numpy as np

SECONDS = 9
# Cosine and sine of one to seven swings a round. Places in hundredths of a leg, the rest in degrees.
WAVES = {
    "px": [-0.05, -0.1, 0.03, 0.01, 0.01, -0.03, 0.04, 0.03, 0.01, -0.0, 0.03, 0.02, -0.0, 0.01],
    "py": [0.01, -0.3, 0.15, -0.06, -0.02, -0.08, -0.01, 0.04, -0.03, -0.03, 0.05, 0.02, 0.01, 0.0],
    "prx": [0.2, 0.16, -0.12, 0.02, -0.04, -0.07, -0.03, 0.05, -0.05, -0.04, 0.07, 0.02, 0.01, 0.02],
    "pry": [0.01, 0.01, 0.05, 0.05, -0.03, 0.03, 0.02, -0.05, 0.01, 0.04, -0.03, -0.05, 0.01, 0.01],
    "prz": [0.03, -0.02, -0.01, -0.02, -0.01, 0.01, -0.01, 0.01, -0.01, -0.0, -0.0, 0.01, -0.0, 0.0],
    "sx": [-0.31, -0.63, -0.08, -0.36, 1.0, -0.32, 0.04, 0.05, 0.05, -0.11, 0.06, 0.04, 0.03, -0.03],
    "sy": [0.03, -0.04, -0.03, 0.15, -0.09, 0.0, -0.01, 0.01, 0.05, 0.03, -0.08, 0.03, 0.01, -0.0],
    "sz": [0.07, -0.07, -0.04, -0.07, 0.09, 0.01, -0.04, 0.03, -0.03, -0.0, 0.03, 0.02, -0.01, 0.02],
    "hx": [0.4, 0.39, 0.25, 0.64, -0.93, 0.28, -0.12, -0.13, -0.0, -0.01, 0.07, 0.1, -0.01, 0.09],
    "hy": [0.02, -0.01, -0.01, -0.11, 0.06, -0.02, -0.03, 0.03, -0.03, -0.01, 0.04, 0.01, 0.0, -0.0],
    "hz": [0.04, 0.04, 0.01, 0.14, -0.13, 0.11, 0.01, -0.0, -0.02, 0.02, -0.02, -0.0, -0.01, 0.02],
}


def at(t):
    """The movement away from the stance at t from 0 to 1."""
    a = 2 * np.pi * t * np.arange(1, 8)
    w = np.stack([np.cos(a), np.sin(a)], 1).ravel()
    return {k: float(w @ v) for k, v in WAVES.items()}
