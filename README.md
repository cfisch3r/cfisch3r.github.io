# My agile Blog with Jekyll

## Setup (macOS)

```bash
brew install ruby@3.4 imagemagick
echo 'export PATH="/opt/homebrew/opt/ruby@3.4/bin:$PATH"' >> ~/.zshrc
```

Open a new terminal, then run this in the project folder:

```bash
bundle install
```

## Preview

```bash
bundle exec jekyll serve
```

The blog is then available at http://localhost:4000. Add `--drafts` to include the posts in `_drafts`.

## New posts

English posts need `lang: en` in their front matter, otherwise they are marked as German. Don't set `locale`: the homepage only lists posts that keep the default.

## Check a build

```bash
bundle exec jekyll build
ruby _scripts/check_site.rb _site
```

The script reports missing images, wrong language codes, fonts loaded from other servers and similar problems. To see whether a change removed or moved any pages, build the old version into another folder first and pass it with `--baseline`.
