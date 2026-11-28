新しい Mac のセットアップは [docs/migration.md](docs/migration.md) の手順に従う。

### 手元の clone から入れ直すとき
```
git clone git@github.com:zerebom/dotfiles.git
make install
```

### how to install on Linux
```zsh

#1. install zsh
sudo apt-get install zsh

#2. install zplug
curl -sL --proto-redir -all,https https://raw.githubusercontent.com/zplug/installer/master/installer.zsh | zsh

#3 .zsh
```

### delete
```
make clean
```

### Q&A
#### perl: warning: Setting locale failed.
https://stackoverflow.com/questions/2499794/how-to-fix-a-locale-setting-warning-from-perl

