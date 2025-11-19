## Stat Scaling Simulation (Pets vs Towers)

This document simulates how our current formulas scale pet stats and combat output across levels and rebirth/ascension, so we can see whether progression feels rewarding without creating absurd gaps between rarities.

### 1. Current Core Formulas (Implemented)

#### 1.1 Level scaling (all stats)

For a pet with base stat \(S_0\) and level \(L\) within a given rebirth:

  For a pet with base stat \(S_0\) and level \(L\):
  \[
  S_\text{lvl} = S_0 \cdot \bigl(1 + 0.1 \cdot (L - 1)\bigr)
  \]
  - Level 1 → multiplier \(= 1.0\)  
  - Level 50 → multiplier \(= 1 + 0.1 \cdot 49 = 5.9\)
  We’ll call the level multiplier:
  \[
  M_\text{lvl}(L) = 1 + 0.1 \cdot (L - 1)
  \]

#### 1.2 Ascension via Rebirth (per pet)

**Important correction:** In this game, rebirth does **not** double the original L1 base stats.  
Instead, it doubles the *max‑level stats of the previous rebirth*, then resets the level.

Let:

- \(S_{L,r}\): stat at level \(L\) and rebirth \(r\)
- \(S_{50,r}\): stat at level 50 and rebirth \(r\)

Then the intended system is:

1. Within a rebirth \(r\), stats level as:
   \[
   S_{L,r} = S_{1,r} \cdot M_\text{lvl}(L)
   \]
2. When you rebirth to \(r+1\):
   \[
   S_{1,r+1} = 2 \cdot S_{50,r}
   \]
   and you then level again from 1 → 50 inside rebirth \(r+1\) using the same \(M_\text{lvl}(\cdot)\).

So, for example:

- \(S_{50,0} = S_{1,0} \cdot M_\text{lvl}(50)\)
- \(S_{1,1} = 2 \cdot S_{50,0} = 2 \cdot S_{1,0} \cdot M_\text{lvl}(50)\)
- \(S_{50,1} = S_{1,1} \cdot M_\text{lvl}(50) = 2 \cdot M_\text{lvl}(50)^2 \cdot S_{1,0}\)

This is *much more explosive* than the simpler “double original base every rebirth” model I initially assumed.

- **Level‑up cost** (independent of pet)  
  From `LevelConfig.GetPetLevelUpCost`:
  \[
  \text{Cost to go from level } L \to L+1 = 100 \cdot L^{1.5}
  \]
  Examples:
  - Level 1→2: \(100 \cdot 1^{1.5} = 100\)
  - Level 10→11: \(100 \cdot 10^{1.5} \approx 3{,}162\)
  - Level 49→50: \(100 \cdot 49^{1.5} = 100 \cdot 343 = 34{,}300\)

- **Damage** (basic and skills share the same final reduction)
  - Basic attack builds a raw damage value:
    \[
    \text{rawBasic} = \text{ATK} \cdot 1
    \]
  - Skills use:
    \[
    \text{skillEffect} = \text{baseEffect} \cdot \text{basisStat} \cdot \text{skillMultiplier}
    \]
    where `basisStat` is ATK / HP / DEF / SPD / WIS depending on the skill.
  - Final applied damage (from `StatCalculator.CalculateDamage`):
    \[
    \text{finalDamage} = \max\bigl(0,\ \lfloor \text{raw} - \text{DEF}_\text{target} \rfloor\bigr)
    \]

- **Energy regen (per basic hit)**  
  From `PetManager.PerformBasicAttack`:
  \[
  \Delta E_\text{per hit} = \text{clamp}(\text{WIS}, 0, 100)
  \]
  So with current implementation:
  - WIS \(< 100\): number of basic hits to reach 100 energy \(\approx \lceil 100 / \text{WIS} \rceil\)
  - WIS \(\ge 100\): full energy in 1 hit.

- **Attack speed / cooldown** (after the latest fix)
  In `AIController.UpdateAttacking`:
  \[
  \text{SPD\%} = \text{clamp}\bigl(\tfrac{\text{SPD}}{100},\ 0,\ 5\bigr)
  \]
  \[
  \text{AtkSpd}_\text{rate} = (\text{SPD\%} + 0.25) \cdot 2
  \]
  We then convert that *rate* to a cooldown:
  \[
  \text{cooldown}_\text{sec} = \frac{1}{\text{AtkSpd}_\text{rate}} \quad (\text{if } \text{AtkSpd}_\text{rate} > 0)
  \]
  Attacks per second \(= \text{AtkSpd}_\text{rate}\).  
  SPD is effectively capped at 500% (SPD = 500) by the clamp; this yields:
  \[
  \text{SPD\%}_\text{max} = 5,\quad \text{AtkSpd}_\text{rate,max} = (5 + 0.25)\cdot 2 = 10.5 \text{ attacks/s}
  \]

### 2. Example Pet: Basic Cat – Raw Stat Scaling

From `PetData`:

```text
Basic Cat (Common)
Base stats: HP 100, DEF 10, SPD 15, WIS 5, ATK 12
Skill: Scratch (Damage, based on ATK)
```

We’ll look at these stages:

- L1, L50 (no ascension)
- R1L1, R1L50 (ascensionLevel = 1)
- R2L1, R2L50
- … up to R7L1, R7L50

Using:
\[
\text{mult}_\text{lvl}(L) = 1 + 0.1 \cdot (L - 1)
\]
\[
\text{mult}_\text{asc}(r) = 2^{r}
\]
\[
S(L, r) = S_0 \cdot \text{mult}_\text{asc}(r) \cdot \text{mult}_\text{lvl}(L)
\]

#### 2.1. Level multipliers

- L1:  \(1.0\)
- L50: \(1 + 0.1 \cdot 49 = 5.9\)

Ascension multipliers:

- R0: \(2^{0} = 1\)
- R1: \(2^{1} = 2\)
- R2: \(2^{2} = 4\)
- R3: \(2^{3} = 8\)
- R4: \(2^{4} = 16\)
- R5: \(2^{5} = 32\)
- R6: \(2^{6} = 64\)
- R7: \(2^{7} = 128\)

#### 2.2. ATK / SPD / WIS snapshots (Basic Cat, corrected rebirth model)

To keep this readable, we’ll focus on R0 and R1 in detail, and then describe higher rebirths qualitatively.

- Base Cat at R0, L1 has:
  - ATK = 12, SPD = 15, WIS = 5.
- At R0, L50 (using \(M_\text{lvl}(50) = 5.9\)):
  - ATK ≈ \(12 \cdot 5.9 = 71\)
  - SPD ≈ \(15 \cdot 5.9 = 89\)
  - WIS ≈ \(5 \cdot 5.9 = 30\)

Now rebirth to R1:

- R1 L1 stats are defined as double the **R0 L50** stats:
  - ATK\_{1,1} ≈ \(2 \cdot 71 = 142\)
  - SPD\_{1,1} ≈ \(2 \cdot 89 = 178\)
  - WIS\_{1,1} ≈ \(2 \cdot 30 = 60\)
- R1 L50 multiplies that again by 5.9:
  - ATK\_{50,1} ≈ \(142 \cdot 5.9 ≈ 838\)
  - SPD\_{50,1} ≈ \(178 \cdot 5.9 ≈ 1{,}050\)
  - WIS\_{50,1} ≈ \(60 \cdot 5.9 ≈ 354\)

So, relative to the original base:

- R0 L50 ≈ 5.9× base.  
- R1 L1 ≈ \(2 \cdot 5.9 = 11.8×\) base.  
- R1 L50 ≈ \(2 \cdot 5.9^2 ≈ 69.6×\) base.

If you repeat this doubling each rebirth (always doubling the *previous max‑level* stats), the growth becomes:

- R2 L50 ≈ \(2^2 \cdot 5.9^3 ≈ 410×\) base.  
- R3 L50 ≈ \(2^3 \cdot 5.9^4 ≈ 2{,}400×\) base.  
- …  
- R7 L50 is astronomically large (well over \(10^5×\) base), which is far beyond what we usually want for “feelable but not broken” progression.

The key takeaway: with the “double previous L50” rule, each rebirth multiplies your *entire* previous cycle’s progression (including level scaling), not just the original base, so gaps between rebirth tiers explode very quickly.

### 3. Derived Combat Metrics (Basic Cat vs. a Standard Target)

Assumptions for comparison:

- Target DEF is fixed at 50 (just as a benchmark; you can change this).  
- We ignore equipment and decoration buffs here (they stack additively or multiplicatively on top).
- Cat’s skill **Scratch** at skill level 1:  
  - `multiplierBasis = "ATK"`, `baseEffect = 1.0`, level‑1 multiplier = 1.0.  
  - So raw skill damage \(\approx \text{ATK}\), same as a basic attack at skill level 1.

#### 3.1. Attack rate

For each stage, attacks per second:
\[
\text{SPD\%} = \min\left(\frac{\text{SPD}}{100},\,5\right)
\]
\[
\text{AtkSpd}_\text{rate} = (\text{SPD\%} + 0.25)\cdot 2
\]

Sample values:

| Stage   | SPD | SPD%   | AtkSpd_rate (attacks/s) |
|--------:|----:|-------:|------------------------:|
| L1 R0   | 15  | 0.15   | (0.15+0.25)\*2 = 0.80   |
| L50 R0  | 89  | 0.89   | (0.89+0.25)\*2 ≈ 2.28   |
| L50 R2  | 355 | 3.55   | (3.55+0.25)\*2 ≈ 7.60   |
| L50 R4  | 1,420 | 5.0 (clamped) | (5+0.25)\*2 = 10.5 |
| L50 R7  | 11,360 | 5.0 (clamped) | 10.5 (cap)        |

Observations:

- Early on, SPD increases give noticeable attack‑rate gains.  
- But by R4+ at high levels, SPD is well beyond the 500% clamp, so everyone hits the same 10.5 attacks/s cap.

#### 3.2. Energy regen

Hits required to reach 100 Energy (ignoring misses):
\[
\text{hitsToFullE} = \left\lceil \frac{100}{\min(\text{WIS}, 100)} \right\rceil
\]

| Stage   | WIS | ΔE / Hit | Hits to 100E |
|--------:|----:|---------:|-------------:|
| L1 R0   | 5   | 5        | 20           |
| L50 R0  | 30  | 30       | 4           |
| L50 R2  | 118 | 100 (clamp) | 1         |
| L1 R4   | 80  | 80       | 2           |
| L50 R3  | 236 | 100 (clamp) | 1         |
| L50 R7  | 3,778 | 100 (clamp) | 1       |

Combined with attack‑rate cap, once WIS is high enough you effectively always have 100E after the first few hits, and further WIS is wasted for regen.

#### 3.3. Basic vs. Skill damage vs. DEF 50

For a given stage, basic raw damage = ATK.  
Final damage:
\[
D_\text{basic} = \max(0, \lfloor \text{ATK} - 50 \rfloor)
\]

Skill **Scratch** at skill level 1 uses the same ATK as basis and multiplier 1.0, so at level 1 it does the same raw amount; at higher skill levels multipliers go above 1.0 and outpace basic attack.

Sample basic damage vs DEF 50:

| Stage   | ATK | Basic dmg vs DEF 50 |
|--------:|----:|--------------------:|
| L1 R0   | 12  | 0                   |
| L50 R0  | 71  | 21                  |
| L50 R2  | 284 | 234                 |
| L50 R4  | 1,134 | 1,084             |
| L50 R7  | 9,062 | 9,012             |

So ascension massively increases raw numbers, but once you are **far above** enemy DEF, extra ATK produces nearly linear returns and can quickly overshoot “interesting” damage ranges.

### 4. What This Tells Us About Fairness / Progression

From the Basic Cat example (and the same math applies to other pets with different bases):

- **Ascension is even more explosive than initially estimated** under the “double L50 then reset” model: by R2–R3, you’re already hundreds to thousands of times above base, and by R7 you are *orders of magnitude* beyond a fresh pet.
- **SPD and WIS both hit hard caps** in terms of their *effective* contribution:
  - SPD: attack‑rate is capped by SPD% clamp (500%), so after some point, more SPD does nothing for speed.
  - WIS: energy regen is capped by `clamp(WIS, 0, 100)`, so once WIS ≥ 100, extra WIS does nothing for regen.
- **ATK has no hard cap**: if enemy DEF doesn’t scale suitably, high‑rebirth cats will one‑shot everything and further progression loses meaning.

This is where the “rare vs common” problem can come from: if rarities get higher base stats *and* the same aggressive ascension scaling, the gap becomes “heaven and earth” even without spending time/effort, and rebirth + rarity multiplies that further.

### 5. Ideas for More Robust Infinite Scaling (Design Only)

These are *design suggestions*, not yet implemented; they are written so we can later convert them into actual code:

- **Damage (keep it rewarding, but sub‑linear in ATK):**
  - Instead of rawDamage \(=\) ATK \(\times\) multiplier, consider:
    \[
    \text{rawDamage} = M_\text{skill} \cdot \bigl( A \cdot \text{ATK}^\alpha + B \cdot \log(1 + \text{ATK}) \bigr)
    \]
    with \(\alpha \in [0.6, 0.85]\).  
    This still rewards ATK heavily early, but the curve bends over at high ATK so R7 isn’t 100× stronger than R5 in practice.

- **Energy regen (more granular and less “instant full”):**
  - Instead of `ΔE/Hit = clamp(WIS, 0, 100)`, use a soft cap:
    \[
    \Delta E_\text{per hit} = E_\text{max} \cdot \bigl( 1 - e^{-k \cdot \text{WIS}} \bigr)
    \]
    with, say, \(E_\text{max} = 50\) and a decay factor \(k\).  
    - Low WIS → ~linear gain.  
    - High WIS → asymptotically approaches \(E_\text{max}\) but never instant 100 in one hit.  
    Then you can also add a **per‑second regen** piece so WIS helps even when not attacking.

- **Attack speed (better than a hard cap):**
  - To avoid everyone hitting the same max rate, use a soft‑capped function:
    \[
    \text{AtkSpd}_\text{rate} = \text{baseRate} + K \cdot \frac{\text{SPD}}{\text{SPD} + C}
    \]
    where:
    - `baseRate` is the minimum attacks/s for SPD=0 (e.g. 0.5).  
    - `K` is max bonus on top (e.g. +4.5 attacks/s).  
    - `C` controls how fast it approaches the cap.

    This gives nice behavior:
    - Each extra SPD point gives diminishing returns.  
    - There’s an upper ceiling, but it’s approached smoothly instead of a hard clamp at 500%.

- **Rarity vs. Rebirth balancing:**
  - Use **rarity as a strong early advantage** (better base stats and maybe better skills) but **make ascension scaling slightly softer** for higher rarities (e.g. smaller \(\alpha\) in ATK^α, or a slightly smaller ascension multiplier per rebirth).
  - Alternatively, give commons higher ascension caps (they can ascend to higher levels) while rares/legendaries have stronger skills but fewer ascension steps, narrowing long‑term differences without removing the “wow” factor.

If you like this direction, the next step would be to pick specific numeric targets (e.g. max 4–5× DPS between R0 and R7 at same rarity) and tune the curves above to hit those targets, then gradually replace the current linear/doubled formulas with these more controlled ones.


