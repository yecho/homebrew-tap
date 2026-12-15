# Quick Start Guide

## For Users (Installation)

```bash
# Add your tap (replace YOUR_USERNAME with your GitHub username)
brew tap YOUR_USERNAME/tap

# Install OpenLogi
brew install --cask openlogi

# Or one-liner
brew install --cask YOUR_USERNAME/tap/openlogi
```

## For You (Setup)

### 1. Fill in SHA256 values

Get the actual checksums for v0.8.20:

```bash
cd /tmp
curl -L -o arm64.dmg https://github.com/AprilNEA/OpenLogi/releases/download/v0.8.20/OpenLogi-v0.8.20-macos-arm64.dmg
curl -L -o x64.dmg https://github.com/AprilNEA/OpenLogi/releases/download/v0.8.20/OpenLogi-v0.8.20-macos-x64.dmg

# On macOS:
shasum -a 256 arm64.dmg
shasum -a 256 x64.dmg
```

Then edit `Casks/openlogi.rb` and replace:
- `REPLACE_WITH_ACTUAL_SHA256_ARM64` → actual ARM64 checksum
- `REPLACE_WITH_ACTUAL_SHA256_X64` → actual x64 checksum

### 2. Update README.md

Replace `yecho` with your actual GitHub username in:
- Installation instructions
- About section

### 3. Create GitHub repository

```bash
# Go to https://github.com/new
# Name: homebrew-tap
# Description: Personal Homebrew tap
# Public
```

### 4. Initialize and push

```bash
cd homebrew-tap
git init
git add .
git commit -m "Initial commit: OpenLogi cask"
git branch -M main
git remote add origin https://github.com/YOUR_USERNAME/homebrew-tap.git
git push -u origin main
```

### 5. Test it

```bash
# On a fresh machine or after removing any existing install
brew tap YOUR_USERNAME/tap
brew install --cask openlogi
```

## File Structure

```
homebrew-tap/
├── README.md                 # Main documentation
├── SETUP.md                  # Detailed setup instructions  
├── QUICKSTART.md            # This file
├── .gitignore               # Git ignore rules
├── Casks/
│   └── openlogi.rb          # OpenLogi cask
├── Formula/                 # (empty, for future CLI tools)
└── .github/
    └── workflows/
        └── update-openlogi.yml  # Auto-update workflow
```

## Automatic Updates (Optional)

To auto-update when OpenLogi releases:

1. Create a GitHub Personal Access Token with `repo` scope
2. Add it as `HOMEBREW_TAP_TOKEN` secret in OpenLogi repo
3. Add this to OpenLogi's `.github/workflows/release.yml`:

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

## Manual Updates

When a new OpenLogi version releases:

```bash
# Option 1: GitHub Actions
# Go to Actions → Update OpenLogi Cask → Run workflow → Enter version

# Option 2: Manual
# Edit Casks/openlogi.rb with new version + SHA256s
git add Casks/openlogi.rb
git commit -m "feat(cask): update openlogi to version X.Y.Z"
git push
```

## Troubleshooting

**"SHA256 mismatch" error**: 
- The checksums don't match the downloaded file
- Re-download and recalculate the checksums

**"Cask openlogi is already installed"**:
- User has the official OpenLogi cask
- They need: `brew uninstall --cask openlogi` first
- Or rename your cask to `openlogi-yecho` to avoid conflict

**Tap not found**:
- Make sure repository is public
- Check username is correct in `brew tap YOUR_USERNAME/tap`
- Repository must be named exactly `homebrew-tap`

## Next Steps

1. ✅ Repository structure created
2. ⏳ Fill in SHA256 values for current release
3. ⏳ Update README with your username
4. ⏳ Create GitHub repo and push
5. ⏳ Test installation
6. ⏳ (Optional) Set up auto-updates

## Support

- [Homebrew Tap Documentation](https://docs.brew.sh/How-to-Create-and-Maintain-a-Tap)
- [Cask Cookbook](https://docs.brew.sh/Cask-Cookbook)
- [GitHub Actions for Homebrew](https://docs.brew.sh/Adding-Software-to-Homebrew)