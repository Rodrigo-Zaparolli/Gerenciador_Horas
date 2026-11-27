"""Use explicit markers instead of list tags that E-Desk spaces after saving.

Keep intentional empty paragraphs/breaks, inline formatting and images intact.
"""
from html import escape
from html.parser import HTMLParser
import re


class CompactLists(HTMLParser):
    def __init__(self):
        super().__init__(convert_charrefs=False)
        self.output = []
        self.lists = []
        self.tags = []

    def handle_starttag(self, tag, attrs):
        original = tag
        prefix = ''
        if tag in {'ul', 'ol'}:
            self.lists.append([tag, 0])
            tag = 'div'
            attrs = [('style', 'margin:0;padding:0;')]
        elif tag == 'li' and self.lists:
            tag = 'div'
            self.lists[-1][1] += 1
            marker = str(self.lists[-1][1]) + '.' if self.lists[-1][0] == 'ol' else '&#8226;'
            prefix = '&nbsp;' * (4 * len(self.lists)) + marker + '&nbsp;&nbsp;'
            attrs = [(key, re.sub(r'padding-left\s*:[^;]*;?', '', value or '', flags=re.I) if key == 'style' else value) for key, value in attrs]
        elif tag == 'p' and self.lists:
            tag = 'div'
        encoded = ''.join(' ' + key + ('' if value is None else '="' + escape(value, quote=True) + '"') for key, value in attrs)
        self.output.append('<' + tag + encoded + '>' + prefix)
        if original not in {'br', 'img', 'hr', 'input', 'meta', 'link', 'wbr', 'source'}:
            self.tags.append((original, tag))

    def handle_startendtag(self, tag, attrs):
        self.handle_starttag(tag, attrs)
        if tag not in {'br', 'img', 'hr', 'input', 'meta', 'link', 'wbr', 'source'}:
            self.handle_endtag(tag)

    def handle_endtag(self, tag):
        if self.tags and self.tags[-1][0] == tag:
            _, translated = self.tags.pop()
            self.output.append('</' + translated + '>')
        else:
            self.output.append('</' + tag + '>')
        if tag in {'ul', 'ol'} and self.lists:
            self.lists.pop()

    def handle_data(self, data):
        self.output.append(data)

    def handle_entityref(self, name):
        self.output.append('&' + name + ';')

    def handle_charref(self, name):
        self.output.append('&#' + name + ';')


def compact_comment_lists(value):
    if not re.search(r'<(?:ul|ol)\b', value, re.I):
        return value
    parser = CompactLists()
    parser.feed(value)
    parser.close()
    return ''.join(parser.output)
