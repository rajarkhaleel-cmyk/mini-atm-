# Git steps: push the Mini ATM project to GitHub

Repository: https://github.com/rajarkhaleel-cmyk/mini-atm-.git

Run these in **Git Bash** or the Visual Studio **Developer PowerShell**, inside the folder that holds `MiniATM.asm` and the other project files.

## 1. One-time setup (each member, on their own PC)

```bash
git config --global user.name  "Your Name"
git config --global user.email "your-github-email@example.com"
```

## 2. First push (from the folder with the project files)

```bash
cd path/to/mini-atm
git init
git branch -M main
git add .                       # all project files (.gitignore skips build output)
git status                      # check that only these files are staged
git commit -m "Add Mini ATM System in MASM with Irvine32"
git remote add origin https://github.com/rajarkhaleel-cmyk/mini-atm-.git
git push -u origin main
```

If GitHub asks for a password, use a **Personal Access Token** (GitHub > Settings > Developer settings > Personal access tokens), or sign in through the browser window Git for Windows opens.

### If the push is rejected because the repo already has a README or licence

```bash
git pull origin main --allow-unrelated-histories
# fix any conflict in README.md if Git reports one, then:
git add README.md
git commit -m "Merge GitHub README with project files"
git push -u origin main
```

## 3. Second member: get the project

```bash
git clone https://github.com/rajarkhaleel-cmyk/mini-atm-.git
cd mini-atm-
```

The repo owner adds the other member under **Settings > Collaborators** so both can push.

## 4. Everyday changes (both members)

```bash
git pull                         # get the partner's latest work first
# ...edit MiniATM.asm in Visual Studio, build, test...
git add MiniATM.asm
git commit -m "Short description of the change"
git push
```

Commit under your own name for the procedures you own (see the work division in README.md), so the history shows both members' contributions.
