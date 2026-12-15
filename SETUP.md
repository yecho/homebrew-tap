# Setup Instructions

This is your personal Homebrew tap for distributing OpenLogi.

## Initial Setup

1. **Create a GitHub repository** named `homebrew-tap`:
   ```bash
   # Go to https://github.com/new
   # Repository name: homebrew-tap
   # Description: Personal Homebrew tap
   # Public repository
   ```

2. **Initialize and push**:
   ```bash
   cd homebrew-tap
   git init
   git add .
   git commit -m "Initial commit: OpenLogi cask"
   git branch -M main
   git remote add origin https://github.com/YOUR_USERNAME/homebrew-tap.git
   git push -u origin main
   ```

3. **Update README.md** with your actual GitHub username:
   - Replace `yecho` with your GitHub username
   - Update the clone URL

## Making It Available

### Option 1: Manual Installation (for testing)

Users can add your tap locally:
```bash
brew tap YOUR_USERNAME/tap https://github.com/YOUR_USERNAME/homebrew-tap
brew install --cask openlogi
```

### Option 2: Public Tap (recommended)

Once pushed to GitHub, users can install with:
```bash
brew tap YOUR_USERNAME/tap
brew install --cask openlogi
```

### Option 3: One-liner (shortest)

Users can install directly:
```bash
brew install --cask YOUR_USERNAME/tap/openlogi
```

## Updating the Cask

### Manual Update

1. Edit `Casks/openlogi.rb`
2. Update the `version` and `sha256` values
3. Commit and push:
   ```bash
   git add Casks/openlogi.rb
   git commit -m "feat(cask): update openlogi to version X.Y.Z"
   git push
   ```

### Automatic Update (via GitHub Actions)

The workflow `.github/workflows/update-openlogi.yml` can be triggered:

1. **Manually** via GitHub Actions UI:
   - Go to Actions tab
   - Select "Update OpenLogi Cask"
   - Click "Run workflow"
   - Enter version (e.g., `0.8.20`)

2. **From OpenLogi repository** (requires setup):
   - Add a step in OpenLogi's release workflow to dispatch an event
   - See below for integration instructions

## Integration with OpenLogi Repository

To automatically update your tap when OpenLogi releases, add this to OpenLogi's `.github/workflows/release.yml`:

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

Then add `HOMEBREW_TAP_TOKEN` secret to OpenLogi repository with a personal access token that can push to your tap repository.

## Current Status

- ✅ Cask file created: `Casks/openlogi.rb`
- ⚠️  SHA256 values need to be filled in for current release
- ✅ GitHub Actions workflow ready
- ✅ README with installation instructions

## Testing Locally

Before pushing, test the cask:

```bash
# Tap locally
brew tap YOUR_USERNAME/tap $(pwd)

# Audit the cask
brew audit --cask openlogi

# Install (will fail due to placeholder SHA256)
brew install --cask openlogi
```

## Getting the SHA256 Values

For the current release (0.8.20):

```bash
# Download DMGs
curl -L -o arm64.dmg https://github.com/AprilNEA/OpenLogi/releases/download/v0.8.20/OpenLogi-v0.8.20-macos-arm64.dmg
curl -L -o x64.dmg https://github.com/AprilNEA/OpenLogi/releases/download/v0.8.20/OpenLogi-v0.8.20-macos-x64.dmg

# Calculate SHA256
sha256sum arm64.dmg
sha256sum x64.dmg
```

Or on macOS:
```bash
shasum -a 256 arm64.dmg
shasum -a 256 x64.dmg
```

Then update `Casks/openlogi.rb` with the actual values.

## Adding More Packages

To add another package:

1. Create `Formula/your-package.rb` for CLI tools
2. Or create `Casks/your-app.rb` for GUI apps
3. Commit and push
4. Users can install: `brew install YOUR_USERNAME/tap/your-package`

## Resources

- [Creating a Tap](https://docs.brew.sh/How-to-Create-and-Maintain-a-Tap)
- [Cask Reference](https://docs.brew.sh/Cask-Cookbook)
- [Formula Reference](https://docs.brew.sh/Formula-Cookbook)
- [GitHub Actions for Homebrew](https://docs.brew.sh/Adding-Software-to-Homebrew#publishing-from-github-actions)