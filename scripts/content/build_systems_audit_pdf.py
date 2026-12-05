#!/usr/bin/env python3
"""Rebuild docs/SYSTEMS_AUDIT.pdf from docs/SYSTEMS_AUDIT.md.

Minimal markdown subset: # / ## / ### headings, pipe-table rows, bullet
and numbered lists, blank-line paragraph breaks. Meant to be stable and
re-runnable from any Python 3.12 with reportlab 5.x.

Usage:  py -3.12 scripts/content/build_systems_audit_pdf.py
"""
from __future__ import annotations
import os, re, sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
SRC = os.path.join(ROOT, "docs", "SYSTEMS_AUDIT.md")
DST = os.path.join(ROOT, "docs", "SYSTEMS_AUDIT.pdf")

try:
    from reportlab.lib.pagesizes import LETTER
    from reportlab.lib.styles import getSampleStyleSheet, ParagraphStyle
    from reportlab.lib import colors
    from reportlab.lib.units import inch
    from reportlab.platypus import (
        SimpleDocTemplate, Paragraph, Spacer, Table, TableStyle, PageBreak,
    )
except ImportError:
    sys.stderr.write(
        "ERROR: reportlab is required. Install with: py -3.12 -m pip install reportlab\n"
    )
    sys.exit(2)


def escape(s: str) -> str:
    return s.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")


def build_story(md: str):
    styles = getSampleStyleSheet()
    body = ParagraphStyle("body", parent=styles["BodyText"], fontSize=9.5,
                          leading=13, spaceAfter=4)
    h1 = ParagraphStyle("h1", parent=styles["Heading1"], fontSize=18,
                        leading=22, spaceAfter=10)
    h2 = ParagraphStyle("h2", parent=styles["Heading2"], fontSize=14,
                        leading=18, spaceAfter=6, spaceBefore=10)
    h3 = ParagraphStyle("h3", parent=styles["Heading3"], fontSize=11,
                        leading=14, spaceAfter=4, spaceBefore=6)
    bullet = ParagraphStyle("bullet", parent=body, leftIndent=14,
                            bulletIndent=2)

    story = []
    lines = md.splitlines()
    i = 0
    while i < len(lines):
        ln = lines[i].rstrip()
        if not ln.strip():
            story.append(Spacer(1, 4))
            i += 1
            continue

        # Pipe table detection: current row + next row looks like |---|...|
        if ln.startswith("|") and i + 1 < len(lines) and re.match(r"^\s*\|[\s\-:|]+\|\s*$", lines[i + 1]):
            # Collect contiguous table rows
            rows_raw = [ln]
            j = i + 2
            while j < len(lines) and lines[j].lstrip().startswith("|"):
                rows_raw.append(lines[j].rstrip())
                j += 1
            rows = []
            for r in rows_raw:
                cells = [c.strip() for c in r.strip().strip("|").split("|")]
                rows.append(cells)
            # Build Table
            ncols = max(len(r) for r in rows)
            for r in rows:
                while len(r) < ncols:
                    r.append("")
            para_rows = []
            cell_style = ParagraphStyle("cell", parent=body, fontSize=8.5, leading=10)
            for ri, r in enumerate(rows):
                para_rows.append([Paragraph(escape(c), cell_style) for c in r])
            col_w = (LETTER[0] - 1.2 * inch) / ncols
            t = Table(para_rows, colWidths=[col_w] * ncols, repeatRows=1)
            t.setStyle(TableStyle([
                ("GRID", (0, 0), (-1, -1), 0.3, colors.grey),
                ("BACKGROUND", (0, 0), (-1, 0), colors.lightgrey),
                ("FONTNAME", (0, 0), (-1, 0), "Helvetica-Bold"),
                ("VALIGN", (0, 0), (-1, -1), "TOP"),
                ("LEFTPADDING", (0, 0), (-1, -1), 4),
                ("RIGHTPADDING", (0, 0), (-1, -1), 4),
                ("TOPPADDING", (0, 0), (-1, -1), 3),
                ("BOTTOMPADDING", (0, 0), (-1, -1), 3),
            ]))
            story.append(t)
            story.append(Spacer(1, 6))
            i = j
            continue

        if ln.startswith("### "):
            story.append(Paragraph(escape(ln[4:]), h3))
        elif ln.startswith("## "):
            story.append(Paragraph(escape(ln[3:]), h2))
        elif ln.startswith("# "):
            story.append(Paragraph(escape(ln[2:]), h1))
        elif ln.lstrip().startswith(("- ", "* ")):
            text = ln.lstrip()[2:]
            story.append(Paragraph("&bull; " + escape(text), bullet))
        elif re.match(r"^\d+\.\s", ln.lstrip()):
            story.append(Paragraph(escape(ln.lstrip()), bullet))
        else:
            # paragraph: coalesce until blank
            buf = [ln]
            k = i + 1
            while k < len(lines) and lines[k].strip() and not lines[k].lstrip().startswith(("-", "*", "#", "|")):
                buf.append(lines[k].rstrip())
                k += 1
            story.append(Paragraph(escape(" ".join(buf)), body))
            i = k
            continue
        i += 1

    return story


def main():
    if not os.path.exists(SRC):
        sys.stderr.write(f"ERROR: source not found: {SRC}\n")
        sys.exit(1)
    with open(SRC, encoding="utf-8") as f:
        md = f.read()
    # Strip BOM if present
    if md.startswith("\ufeff"):
        md = md.lstrip("\ufeff")
    doc = SimpleDocTemplate(
        DST, pagesize=LETTER,
        leftMargin=0.6 * inch, rightMargin=0.6 * inch,
        topMargin=0.6 * inch, bottomMargin=0.6 * inch,
        title="Bellmire HD - Systems Audit",
        author="Bellmire HD Supervisor",
    )
    story = build_story(md)
    flowable_count = len(story)  # doc.build() consumes the list
    doc.build(story)
    print(f"Wrote {DST} ({os.path.getsize(DST)} bytes, {flowable_count} flowables)")


if __name__ == "__main__":
    main()
