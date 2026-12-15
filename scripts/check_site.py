#!/usr/bin/env python3
"""Checks every page of the site before it is published (CI, and agents
before pushing): each HTML file parses with a <title>, every local href/src
target exists, and every sitemap.xml URL is a page in this repository.
Standard library only. Exit 1 with one line per problem."""
from html.parser import HTMLParser
from pathlib import Path
from urllib.parse import unquote, urlsplit
import sys
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parent.parent
SITE = 'fireshark.tech'
EXTERNAL = ('http:', 'https:', 'mailto:', 'tel:', 'data:', 'javascript:', 'sms:', '//')


class Page(HTMLParser):
    def __init__(self):
        super().__init__(convert_charrefs=True)
        self.links, self.title = [], False

    def handle_starttag(self, tag, attrs):
        if tag == 'title':
            self.title = True
        for name, value in attrs:
            if name in ('href', 'src') and value:
                self.links.append(value.strip())
            elif name == 'srcset' and value:
                self.links += [part.split()[0] for part in value.split(',') if part.strip()]


def target(page, link):
    """The repository file a local link points at, or None for external ones."""
    if link.startswith('#') or link.lower().startswith(EXTERNAL):
        return None
    path = unquote(urlsplit(link).path)
    if not path:
        return None
    base = ROOT if path.startswith('/') else page.parent
    resolved = (base / path.lstrip('/')).resolve()
    return resolved / 'index.html' if path.endswith('/') or resolved.is_dir() else resolved


def main():
    problems = []
    pages = sorted(p for p in ROOT.rglob('*.html') if '.git' not in p.parts)
    for page in pages:
        rel = page.relative_to(ROOT)
        parser = Page()
        try:
            parser.feed(page.read_text(encoding='utf-8'))
            parser.close()
        except (UnicodeDecodeError, ValueError) as error:
            problems.append(f'{rel}: does not parse ({error})')
            continue
        if not parser.title:
            problems.append(f'{rel}: no <title>')
        for link in parser.links:
            path = target(page, link)
            if path is None:
                continue
            if ROOT not in path.parents and path != ROOT:
                problems.append(f'{rel}: link {link!r} leaves the site')
            elif not path.is_file():
                problems.append(f'{rel}: link {link!r} points at a missing file')
    sitemap = ROOT / 'sitemap.xml'
    if sitemap.is_file():
        namespace = {'s': 'http://www.sitemaps.org/schemas/sitemap/0.9'}
        for loc in ET.parse(sitemap).getroot().findall('s:url/s:loc', namespace):
            url = urlsplit((loc.text or '').strip())
            if url.netloc != SITE:
                problems.append(f'sitemap.xml: {url.geturl()} is not on {SITE}')
                continue
            path = (ROOT / unquote(url.path).lstrip('/')).resolve()
            page = path / 'index.html' if url.path.endswith('/') or path.is_dir() else path
            if not page.is_file():
                problems.append(f'sitemap.xml: {url.geturl()} has no page in the repository')
    for problem in problems:
        print(problem)
    print(f'{len(pages)} pages checked, {len(problems)} problems', file=sys.stderr)
    return 1 if problems else 0


if __name__ == '__main__':
    sys.exit(main())
