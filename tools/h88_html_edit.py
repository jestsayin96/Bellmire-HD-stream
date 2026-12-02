import sys

html_path = sys.argv[1]
with open(html_path, 'r', encoding='utf-8') as f:
    content = f.read()

# Update the map section h2 subtitle to match C-329 copy
old = '<h2 class="title light">Map of Bellmire <small>a plan view of the town</small></h2>'
new = '<h2 class="title light">Map of Bellmire <small>a plan view of the town at its present size</small></h2>'

if old in content:
    content = content.replace(old, new)
    print("Updated map h2 subtitle")
else:
    print("WARNING: Could not find old h2")

with open(html_path, 'w', encoding='utf-8') as f:
    f.write(content)

print("Done")
