---
layout: page
title: Tags
---
<ul class="related-posts">
  {% for tag in site.tags %}
    <li>
      <a href="{{ tag[0] | xml_escape }}">
        {{ tag[0] }}
      </a>
      ({{ tag[1].size }})
      <sup>
        <a href="/feeds-by-tag/{{ tag[0] }}.xml">
          <span class="icon-rss"></span>
          <span class="sr-only">RSS for {{ tag[0] }}</span>
        </a>
      </sup>
    </li>
  {% endfor %}
</ul>
