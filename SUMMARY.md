# Your Homebrew Tap - Ready to Deploy!

## What's Been Created

Your personal Homebrew tap is ready at `/Users/yecho/proj/OpenLogi/homebrew-tap/` with:

### Files Created

1. **README.md** - User-facing documentation with installation instructions
2. **Casks/openlogi.rb** - The OpenLogi cask (needs SHA256 values filled in)
3. **.github/workflows/update-openlogi.yml** - Automated update workflow
4. **SETUP.md** - Detailed setup instructions
5. **QUICKSTART.md** - Quick reference guide
6. **.gitignore** - Standard ignore rules

## What You Need to Do

### Step 1: Get SHA256 Checksums

Download the current release and calculate checksums:

```bash
cd /tmp
curl -L -o arm64.dmg https://github.com/AprilNEA/OpenLogi/releases/download/v0.8.20/OpenLogi-v0.8.20-macos-arm64.dmg
curl -L -o x64.dmg https://github.com/AprilNEA/OpenLogi/releases/download/v0.8.20/OpenLogi-v0.8.20-macos-x64.dmg

# On macOS:
shasum -a 256 arm64.dmg
shasum -a 256 x64.dmg
```

### Step 2: Update the Cask

Edit `Casks/openlogi.rb` and replace:
- `REPLACE_WITH_ACTUAL_SHA256_ARM64` → ARM64 checksum from step 1
- `REPLACE_WITH_ACTUAL_SHA256_X64` → x64 checksum from step 1

### Step 3: Update README

Replace `yecho` with your actual GitHub username in `README.md`:
- Line with `brew tap yecho/tap`
- Line with `https://github.com/yecho/homebrew-tap`
- Line with `[@yecho]`

### Step 4: Create GitHub Repository

1. Go to https://github.com/new
2. Repository name: `homebrew-tap` (must be exactly this)
3. Description: "Personal Homebrew tap"
4. Visibility: **Public** (required for Homebrew)
5. Don't initialize with README (we already have one)

### Step 5: Push to GitHub

```bash
cd /Users/yecho/proj/OpenLogi/homebrew-tap
git init
git add .
git commit -m "Initial commit: OpenLogi cask"
git branch -M main
git remote add origin https://github.com/YOUR_USERNAME/homebrew-tap.git
git push -u origin main
```

### Step 6: Test It

On any machine:

```bash
# Add your tap
brew tap YOUR_USERNAME/tap

# Install OpenLogi
brew install --cask openlogi

# Or the one-liner
brew install --cask YOUR_USERNAME/tap/openlogi
```

## How Users Will Install

Once published, users can install with:

```bash
# Method 1: Two commands
brew tap YOUR_USERNAME/tap
brew install --cask openlogi

# Method 2: One command
brew install --cask YOUR_USERNAME/tap/openlogi
```

## Automatic Updates (Optional)

To automatically update your tap when OpenLogi releases:

1. **Create a Personal Access Token** at https://github.com/settings/tokens
   - Scopes: `repo` (full control of private repositories)
   - Save the token

2. **Add secret to OpenLogi repository**:
   - Go to OpenLogi repo → Settings → Secrets and variables → Actions
   - Add secret: `HOMEBREW_TAP_TOKEN` = your token

3. **Add workflow step** to OpenLogi's `.github/workflows/release.yml`:

```yaml
  - name: Dispatch homebrew tap update
    if: needs.version.outputs.channel == 'stable'
    uses: peter-evans/repository-dispatch@v2
    with:
      token: ${{ secrets.HOMEBREW_TAP_TOKEN }}
      repository: YOUR_USERNAME/homebrew-tap
      event-type: update-openlogi
      client-payload: '{"version": "${{ needs.version.outputs.version }}"}'
```

Then your tap will automatically update when stable releases are published!

## Manual Updates

When you want to update manually:

```bash
# Option 1: Use GitHub Actions
# Go to your repo → Actions → "Update OpenLogi Cask" → Run workflow
# Enter version number (e.g., 0.8.21)

# Option 2: Manual update
cd homebrew-tap
# Edit Casks/openlogi.rb with new version and checksums
git add Casks/openlogi.rb
git commit -m "feat(cask): update openlogi to version 0.8.21"
git push
```

## Adding More Packages Later

Your tap can host multiple packages:

```
homebrew-tap/
├── Casks/
│   ├── openlogi.rb      # GUI apps
│   └── another-app.rb   # Another GUI app
└── Formula/
    └── cli-tool.rb      # CLI tools (install to /usr/local)
```

Users install them with:
```bash
brew install --cask YOUR_USERNAME/tap/another-app
brew install YOUR_USERNAME/tap/cli-tool
```

## Troubleshooting

### "SHA256 mismatch"
- The checksums don't match
- Re-download the DMG and recalculate

### "Cask already installed"
- User has official OpenLogi cask
- Solution: rename your cask to `openlogi-custom` or have them uninstall first

### "Tap not found"
- Repository must be named exactly `homebrew-tap`
- Must be public
- Username must be correct

### Testing locally before pushing

```bash
# Tap locally
brew tap test/tap $(pwd)

# Audit
brew audit --cask openlogi

# Untap when done
brew untap test/tap
```

## Documentation Files

- **README.md** - What users see on GitHub
- **QUICKSTART.md** - Fast reference for you
- **SETUP.md** - Detailed instructions and integration guide

## Next Actions

1. ✅ Tap structure created
2. ⏳ Calculate SHA256 for v0.8.20
3. ⏳ Update cask with real checksums
4. ⏳ Replace `yecho` with your username in README
5. ⏳ Create GitHub repo `homebrew-tap`
6. ⏳ Push and test
7. ⏳ (Optional) Set up auto-updates

## Resources

- [Homebrew Tap Guide](https://docs.brew.sh/How-to-Create-and-Maintain-a-Tap)
- [Cask Reference](https://docs.brew.sh/Cask-Cookbook)
- [GitHub Actions for Homebrew](https://docs.brew.sh/Adding-Software-to-Homebrew#publishing-from-github-actions)

---

**You're ready to go!** Just fill in the SHA256 values, update your username, create the GitHub repo, and push. Users will be able to `brew install --cask YOUR_USERNAME/tap/openlogi` immediately.