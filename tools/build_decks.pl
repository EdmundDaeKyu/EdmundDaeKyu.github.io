#!/usr/bin/perl
# 기획서 · 작업 내역 슬라이드(claude.ai Slides 원본)를 사이트 페이지로 엮는다.
#
#   perl tools/build_decks.pl
#
# src/decks/<덱>/deck.json의 order 순서로 slides/<id>.html을 읽어 페이지 하나로 만든다.
# 기획서 덱은 edgerunners/plan/<덱>.html, 작업 내역 덱은 edgerunners/log/index.html,
# 역기획서 덱은 analysis/<덱>.html, 보스전 기획서('fight' 묶음)는 combat/plan.html로 나간다. 기획서 목록(edgerunners/plan/index.html)과
# 역기획서 목록(analysis/index.html)도 여기서 만든다(장 수가 덱과 어긋나지 않게).
# 고찰(essays/)은 src/essays/<id>.html 본문을 @ESSAYS 순서로 감싸 essays/<id>.html과 목록으로 낸다.
# 고찰에 싣는 발표 자료 덱('talk' 묶음)은 essays/<덱>.html로 나가고, 고찰 목록에 카드가 붙는다.
#
# 장마다 아래에 붙는 설명은 src/decks/<덱>/notes/<id>.md에서 온다(형식: tools/NOTES_FORMAT.md).
# 그 파일이 없으면 슬라이드의 <aside>(발표자 노트)를 한 문단으로 쓴다.
# /_blob/<id> 그림은 tools/images.tsv에 적힌 assets/img/<이름>.webp로 바꾸고, 짝이 없으면 멈춘다.
# 그림에 붙은 영상(data-video="/_blob/<id>")은 tools/videos.tsv에 적힌 assets/video/<이름>.mp4로 바꾼다.
# 페이지에서는 그 그림을 누르면 영상이 재생된다(assets/js/deck.js).
use strict;
use warnings;
use utf8;
use JSON::PP ();
binmode STDOUT, ':encoding(UTF-8)';
binmode STDERR, ':encoding(UTF-8)';

# [id, 묶음, 제목, 목록 카드 이름, 소개, 목록 카드 그림, (역기획서 · 발표 자료) 카드에 붙는 이름, (발표 자료) 날짜, 부제]
my @DECKS = (
  ['overview', 'plan', '개요 기획서', '개요 기획서', '게임 정의, 핵심 재미, 한 판의 구조, 빌드 조합, 2077 무기 · 사이버웨어 재설계를 요약했습니다.', 'portfolio_hero'],
  ['system',   'plan', '시스템 기획서', '시스템', '무기, 사이버웨어 8부위와 레벨, 프로토타입, 해킹, 성장, 경제, 회차를 다룹니다.', 'portfolio_netrunner'],
  ['combat',   'plan', '전투 규칙 기획서', '전투 규칙', '대시 거리와 충전 시간, 공격 예고 규칙, 피해 기준표, 피해 하한, 대시로 피할 수 없는 위협을 다룹니다.', 'portfolio_crowd'],
  ['level',    'plan', '레벨 기획서', '레벨', '맵 제작 순서, 격자 규칙, 맵 목록, 첫 판의 요소 등장 순서, 웨이브, 방 종류, 보스를 다룹니다.', 'combat_pinwheel_top'],
  ['growth',   'plan', '성장 기획서', '성장', '경험치, 명상, 숙련도, 코인, 회차, 사망 후에도 남는 항목을 다룹니다.', 'growth_meditation'],
  ['tutorial', 'plan', '튜토리얼 기획서', '튜토리얼', '첫 판에만 나오는 숲속 맵 3개와 시간을 멈추는 코칭 컷, 수행 조건에 따른 단계 진행을 다룹니다.', 'trail_overview_1'],
  ['process',  'log',  '작업 내역', '작업 내역', '62일 동안의 개발 과정과 기각 · 개편한 결정, 플레이 검증으로 바꾼 항목을 정리했습니다.', 'portfolio_boss'],
  # 역기획서 — 다른 게임의 레벨 · 시스템을 기획자 입장에서 다시 읽은 덱. 목록과 홈 카드에 이 순서로 나간다
  ['lol1',     'study', '소환사의 협곡 레벨디자인 역기획 (1편)', '소환사의 협곡 레벨디자인', '라인 3개와 정글, 오브젝트, 시야 배치가 공정성과 역할 분담, 국면 전환을 만드는 구조를 정리했습니다.', 'lol1_01', '리그 오브 레전드'],
  ['lol2',     'study', '소환사의 협곡 미니언·포탑 시스템 기획 (2편)', '미니언 · 포탑 시스템 기획', '설계 목표에서 미니언 골드 · 경험치와 포탑 수치를 정하고, 라인전 경제와 14분 기준점, 보완 기획을 다룹니다.', 'lol2_02', '리그 오브 레전드'],
  ['limgrave', 'study', '엘든 링 림그레이브 레벨디자인 기획서', '림그레이브 레벨디자인', '지도 · 밀도 · 시야 · 인식거리의 장단점을 정리하고, 축복의 인도가 만드는 초반 공백과 이탈을 짚어 성장할 곳을 알려 주는 개선안 3가지를 제안했습니다.', 'limgrave_card', '엘든 링'],
  ['genshin',  'study', '원신 몬드 레벨디자인 역기획', '몬드 레벨디자인', '몬드성과 신상을 기준점으로 외곽 보스 · 보상 배치와 정비 · 탐험 순환이 탐험 범위를 넓히는 구조를 정리하고 개선안을 제안했습니다.', 'genshin_01', '원신'],
  ['clash',    'study', '클래시로얄 레벨디자인 역기획', '아레나 레벨디자인', '고정된 전장의 대칭과 다리 · 강이 만드는 선택, 엘릭서 비용, 공격 · 방어의 분화를 정리하고 전장 변경안을 제안했습니다.', 'clash_01', '클래시 로얄'],
  # 보스전 기획서 — 전투(combat/) 섹션에 싣는 덱. combat/plan.html로 나간다
  ['bossfight', 'fight', '기업 히트맨 보스전 기획서', '보스전 기획서', '전투의 핵심 구조와 플레이어 대응 체계, 예고, 캐릭터 컨셉과 디자인, 보스 AI와 패턴, 타격 연출을 다룹니다.', 'bossplan_cover'],
  # 발표 자료 — 고찰(essays/)에 싣는 덱. 고찰 목록과 홈 카드에 이 순서로 나간다
  ['fun',      'talk',  '내가 생각하는 게임의 재미, 그리고 중요한 부분', '게임의 재미 — 판단 · 기대 · 피드백의 순환', '재미를 판단 · 기대 · 피드백의 순환으로 정의하고, 재미가 몰입과 애정으로 쌓이는 구조를 세키로 · 사이버펑크 2077 · 원신 사례로 설명한 발표 자료입니다.', 'limgrave_erdtree', '발표 자료', '2026.11.16', '순환이 재미가 되고, 쌓여서 몰입과 애정으로'],
  ['feel',     'talk',  '좋은 전투 손맛의 특징 — 1부', '전투의 손맛 — 세키로와 팬텀 블레이드 제로', '공격 한 번을 휘두름 · 닿음 · 결과의 세 순간으로 나누고, 직접 플레이한 영상을 프레임 단위로 확인해 세키로와 팬텀 블레이드 제로의 손맛을 비교한 발표 자료입니다.', 'feel_sek_cover', '발표 자료', '2026.11', '한땀한땀 쌓아가는 공방과 흐름으로 밀고 들어가는 공방'],
);

# Edgerunners 묶음(기획서 · 작업 내역)인가. 역기획서('study')와 발표 자료('talk')는 사이트 뿌리 바로 아래 폴더로 나간다
sub is_er { my ($group) = @_; return $group eq 'plan' || $group eq 'log'; }

my $root = $0; $root =~ s{[\\/]tools[\\/][^\\/]+$}{}; $root = '.' if $root eq $0;

sub slurp { my ($p) = @_; open my $f, '<:encoding(UTF-8)', $p or die "$p: $!"; local $/; my $t = <$f>; close $f; return $t; }
sub spit { my ($p, $t) = @_; open my $f, '>:encoding(UTF-8)', $p or die "$p: $!"; print $f $t; close $f; }
sub esc { my ($t) = @_; $t =~ s/&/&amp;/g; $t =~ s/</&lt;/g; $t =~ s/>/&gt;/g; return $t; }

# ── 설명(notes/<id>.md) → HTML ──

sub inline {
  my ($t) = @_;
  $t = esc($t);
  $t =~ s{`([^`]+)`}{<code>$1</code>}g;
  $t =~ s{\*\*([^*]+)\*\*}{<strong>$1</strong>}g;
  $t =~ s{\[([^\]]+)\]\(([^)\s]+)\)}{<a href="$2">$1</a>}g;
  return $t;
}

sub table_html {
  my @rows = @_;
  my $h = qq(<div class="n-table"><table>\n);
  for my $i (0 .. $#rows) {
    my $r = $rows[$i];
    $r =~ s/^\s*\|//; $r =~ s/\|\s*$//;
    my @c = map { my $x = $_; $x =~ s/^\s+|\s+$//g; $x =~ s/\\\|/|/g; inline($x) } split /(?<!\\)\|/, $r;
    my $tag = $i == 0 ? 'th' : 'td';
    $h .= '<tr>' . join('', map { "<$tag>$_</$tag>" } @c) . "</tr>\n";
  }
  return $h . "</table></div>\n";
}

sub item_parts {
  my ($t) = @_;
  my ($a, $b) = split /\s+\|\s+/, $t, 2;
  return (inline($a), defined $b ? inline($b) : '');
}

sub fence_html {
  my ($kind, $items, $raw, $where) = @_;
  if ($kind eq 'svg') {
    die "$where: ::: svg 안에 <svg>가 없다\n" unless $raw =~ /<svg\b/;
    return qq(<div class="n-svg">$raw</div>\n);
  }
  die "$where: ::: $kind 안에 항목이 없다\n" unless @$items;
  my %tag = (flow => ['ol', 'n-flow', 'li'], cards => ['div', 'n-cards', 'div'], stats => ['div', 'n-stats', 'div']);
  my $t = $tag{$kind} or die "$where: 모르는 블록 ::: $kind\n";
  my ($outer, $class, $inner) = @$t;
  my $h = qq(<$outer class="$class">);
  for my $it (@$items) {
    my ($a, $b) = item_parts($it);
    $h .= "<$inner><b>$a</b>" . ($b ne '' ? "<span>$b</span>" : '') . "</$inner>";
  }
  return $h . "</$outer>\n";
}

sub render_note {
  my ($md, $where) = @_;
  $md =~ s/\r//g;
  my $head = '';     # 첫 ## 앞(칸 밖, 전체 폭)
  my @boxes;         # [제목, 전체 폭?, html]
  my $html = '';
  my $list = '';
  my @rows;
  my ($fence, @items, $raw);
  my $flush = sub {
    if ($list ne '') { $html .= "</$list>\n"; $list = ''; }
    if (@rows) { $html .= table_html(@rows); @rows = (); }
  };
  my $close = sub {
    $flush->();
    if (@boxes) { $boxes[-1][2] = $html; } else { $head = $html; }
    $html = '';
  };
  for my $line (split /\n/, $md) {
    if (defined $fence) {
      if ($line =~ /^:::\s*$/) { $html .= fence_html($fence, \@items, $raw, $where); undef $fence; next; }
      if ($fence eq 'svg') { $raw .= "$line\n"; next; }
      next if $line =~ /^\s*$/;
      if ($line =~ /^-\s+(.*?)\s*$/) { push @items, $1; next; }
      die "$where: ::: $fence 안에는 '- ' 항목만 쓴다: $line\n";
    }
    if ($line =~ /^:::\s*(\w+)\s*$/) { $flush->(); $fence = $1; @items = (); $raw = ''; next; }
    if ($line =~ /^##\s+(.*?)\s*$/) {
      $close->();
      my $t = $1;
      my $wide = $t =~ s/\s*!wide$// ? 1 : 0;
      push @boxes, [inline($t), $wide, ''];
      next;
    }
    if ($line =~ /^###\s+(.*?)\s*$/) { $flush->(); $html .= '<h4>' . inline($1) . "</h4>\n"; next; }
    if ($line =~ /^>\s*(.*?)\s*$/) { $flush->(); $html .= '<p class="n-key">' . inline($1) . "</p>\n"; next; }
    if ($line =~ /^\s*\|/) {
      if ($list ne '') { $html .= "</$list>\n"; $list = ''; }
      push @rows, $line unless $line =~ /^\s*\|[\s:|-]+\|\s*$/;
      next;
    }
    if ($line =~ /^-\s+(.*?)\s*$/ || $line =~ /^\d+\.\s+(.*?)\s*$/) {
      my $text = $1;
      my $want = $line =~ /^-/ ? 'ul' : 'ol';
      if ($list ne $want) { $flush->(); $html .= "<$want>\n"; $list = $want; }
      $html .= '<li>' . inline($text) . "</li>\n";
      next;
    }
    if ($line =~ /^\s*$/) { $flush->(); next; }
    $flush->();
    $line =~ s/^\s+|\s+$//g;
    $html .= '<p>' . inline($line) . "</p>\n";
  }
  die "$where: ::: $fence 블록이 닫히지 않았다\n" if defined $fence;
  $close->();
  my $narrow = grep { !$_->[1] } @boxes;
  my $cols = $narrow <= 1 ? 1 : ($narrow == 2 || $narrow == 4) ? 2 : 3;
  my $grid = join('', map {
    qq(<div class="n-box) . ($_->[1] ? ' wide' : '') . qq("><h3>$_->[0]</h3>\n$_->[2]</div>\n)
  } @boxes);
  return ($head, @boxes ? qq(<div class="n-grid c$cols">\n$grid</div>\n) : '');
}

# ── 그림 짝 ──

my %img;
for my $line (split /\n/, slurp("$root/tools/images.tsv")) {
  next if $line =~ /^\s*(#|$)/;
  my ($id, $name) = split /\t/, $line;
  $img{$id} = $name;
}

# ── 영상 짝 ──

my %vid;
if (-e "$root/tools/videos.tsv") {
  for my $line (split /\n/, slurp("$root/tools/videos.tsv")) {
    next if $line =~ /^\s*(#|$)/;
    my ($id, $name) = split /\t/, $line;
    $vid{$id} = $name;
  }
}

# 형식 v5 덱은 꾸밈을 클래스로 적고 src/decks/<덱>/deck.css에 둔다.
# 사이트 스타일(.card · .eyebrow 등)과 섞이지 않게 선택자를 .slide-frame.v5 안으로 좁혀 페이지 머리에 싣는다.
sub scoped_css {
  my ($css) = @_;
  $css =~ s{/\*.*?\*/}{}gs;
  my $out = <<'CSS';
.slide-frame.v5 section .card { border: 0; border-radius: 0; overflow: visible; }
.slide-frame.v5 section .eyebrow { text-transform: none; }
.slide-frame.v5 section .shot { background: none; border-radius: 0; }
.slide-frame.v5 section h1, .slide-frame.v5 section h2 { font-synthesis: none; }
CSS
  while ($css =~ /([^{}]+)\{([^{}]*)\}/g) {
    my ($sel, $body) = ($1, $2);
    $body =~ s/\s+/ /g; $body =~ s/^\s+|\s+$//g;
    my @s;
    for my $x (split /,/, $sel) {
      $x =~ s/^\s+|\s+$//g;
      push @s, $x =~ /^section\b(.*)$/ ? ".slide-frame.v5 > section$1" : ".slide-frame.v5 section $x";
    }
    $out .= join(', ', @s) . " { $body }\n";
  }
  return $out;
}

sub page_path {
  my ($d) = @_;
  return 'edgerunners/log/index.html' if $d->[1] eq 'log';
  return "analysis/$d->[0].html" if $d->[1] eq 'study';
  return "essays/$d->[0].html" if $d->[1] eq 'talk';
  return 'combat/plan.html' if $d->[1] eq 'fight';
  return 'edgerunners/plan/index.html' if $d->[0] eq 'overview';  # 기획서 탭을 누르면 개요 기획서가 바로 보인다
  return "edgerunners/plan/$d->[0].html";
}

# 사이트 뿌리까지의 상대 경로. edgerunners/<묶음>/는 두 단계, analysis/ · essays/는 한 단계 아래다
sub up_of { my ($group) = @_; return is_er($group) ? '../../' : '../'; }

# 같은 묶음 안에서 앞뒤 덱 링크. Edgerunners 페이지는 edgerunners/<묶음>/, 역기획서는 analysis/ 아래에 있다.
# 덱별 기획 요약 보기 페이지. 기획서는 plan/summary-<덱>.html, 작업 내역은 log/summary.html
sub summary_file { my ($d) = @_; return $d->[1] eq 'log' ? 'summary.html' : "summary-$d->[0].html"; }

sub link_to {
  my ($from, $to) = @_;
  my $file = ($to->[1] eq 'log' || $to->[0] eq 'overview') ? '' : "$to->[0].html";
  return $from->[1] eq $to->[1] ? ($file eq '' ? './' : $file) : "../$to->[1]/$file";
}

sub tabs {
  my ($on) = @_;
  my @t = (['game', '../', '게임'], ['plan', '../plan/', '기획서'], ['log', '../log/', '작업 내역']);
  return '<nav class="tabs">' . join('', map { '<a' . ($_->[0] eq $on ? ' class="on"' : '') . qq( href="$_->[1]">$_->[2]</a>) } @t) . '</nav>';
}

# 전투 섹션의 탭. 나머지 여덟 장은 손으로 쓴 페이지라 메뉴를 바꾸면 거기서도 고친다
sub combat_tabs {
  my ($on) = @_;
  my @t = (['', './', '개요'], ['plan', 'plan.html', '기획서'], ['rules', 'rules.html', '전투 규칙'], ['ai', 'boss-ai.html', '보스 AI'], ['patterns', 'patterns.html', '패턴'], ['tuning', 'tuning.html', '조정 기록 · 도구']);
  return '<nav class="tabs" style="flex-wrap: wrap">' . join('', map { '<a' . ($_->[0] eq $on ? ' class="on"' : '') . qq( href="$_->[1]">$_->[2]</a>) } @t) . '</nav>';
}

# 머리 메뉴. $on은 'edgerunners' 또는 'analysis' (전투 combat/ 페이지는 손으로 쓴 것이라 메뉴를 거기서도 고친다)
sub site_nav {
  my ($up, $on) = @_;
  my @m = (['home', '', '홈'], ['edgerunners', 'edgerunners/', 'Edgerunners'], ['combat', 'combat/', '전투'], ['analysis', 'analysis/', '역기획서'], ['essays', 'essays/', '고찰'], ['ai', 'ai/', 'AI 활용']);
  return '<nav>' . join('', map { '<a' . ($_->[0] eq $on ? ' class="on"' : '') . qq( href="$up$_->[1]">$_->[2]</a>) } @m) . '</nav>';
}

sub shell {
  my (%a) = @_;
  $a{up} //= '../../';
  $a{main_class} //= 'wrap';
  $a{nav} //= site_nav($a{up}, 'edgerunners');
  return <<"HTML";
<!doctype html>
<html lang="ko">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>$a{title}</title>
<meta name="description" content="$a{desc}">
<link rel="stylesheet" href="$a{up}assets/css/site.css">
$a{head}</head>
<body>
<div class="scroll-root">
<header class="site-head"><div class="$a{main_class}">
<a class="brand" href="$a{up}">장대규</a>
$a{nav}
</div></header>
<main class="$a{main_class}">
$a{tabs}
$a{body}</main>
<footer class="foot"><div class="wrap">© 장대규 · 글꼴: 페이퍼로지(Paperlogy, SIL OFL 1.1)</div></footer>
</div>
$a{tail}</body>
</html>
HTML
}

# 장 제목: 첫 h1/h2의 글자. 표지는 '표지'
sub slide_title {
  my ($html) = @_;
  return '표지' if $html =~ /<section[^>]*id="[^"]*cover/;
  my ($t) = $html =~ m{<h[12][^>]*>(.*?)</h[12]>}s;
  $t = '' unless defined $t;
  $t =~ s/<br\s*\/?>/ /g; $t =~ s/<[^>]+>//g; $t =~ s/&nbsp;|&#160;/ /g; $t =~ s/\s+/ /g; $t =~ s/^\s+|\s+$//g;
  return $t eq '' ? '(제목 없음)' : $t;
}
# 덱의 sections → {시작 장 id => [번호, 설명]}. 설명은 사이트에서 구획 제목으로 쓴다
sub sections_of {
  my ($dir) = @_;
  my $j = JSON::PP->new->utf8->decode(do { open my $f, '<:raw', "$dir/deck.json" or die; local $/; <$f> });
  my $sec = $j->{sections} || {};
  my %pos; my $i = 0; $pos{$_} = $i++ for @{ $j->{order} };
  my @s = sort { $pos{$a->{start}} <=> $pos{$b->{start}} } grep { exists $pos{$_->{start}} } values %$sec;
  my %m; my $k = 0;
  $m{$_->{start}} = [++$k, $_->{description}] for @s;
  return \%m;
}
my %titles;
my %secs;
for my $d (grep { is_er($_->[1]) } @DECKS) {
  my $dir = "$root/src/decks/$d->[0]";
  my ($order) = slurp("$dir/deck.json") =~ /"order"\s*:\s*\[(.*?)\]/s;
  my @oids = ($order =~ /"([^"]+)"/g);
  $titles{$d->[0]} = [ map { slide_title(slurp("$dir/slides/$_.html")) } @oids ];
  $titles{"$d->[0]:ids"} = \@oids;
  $secs{$d->[0]} = sections_of($dir);
}

# Edgerunners 기획서 · 작업 내역 페이지 왼쪽 목차. 모든 덱의 모든 장을 한 단계로 나열한다
sub doc_index {
  my ($cur) = @_;
  my @er = grep { is_er($_->[1]) } @DECKS;
  my $h = qq(<details class="doc-index" open><summary>기획서 목차</summary>\n<a class="di-pdf" href="@{[ $cur->[1] eq 'log' ? '../plan/' : '' ]}summary.html">전체 기획 요약 · 14장</a>\n);
  my $k = 0;
  for my $d (@er) {
    my $href = link_to($cur, $d);
    $href = '' if $d->[0] eq $cur->[0];
    my $label = $d->[1] eq 'log' ? '작업 내역' : $d->[0] eq 'overview' ? '개요' : sprintf('세부 %02d', ++$k);
    $h .= '<div class="di-deck' . ($d->[0] eq $cur->[0] ? ' on' : '') . qq("><a class="di-title" href="@{[ $href eq '' ? '#top' : $href ]}"><span>$label</span>$d->[3]</a><ol>);
    my $i = 0;
    my $ids = $titles{"$d->[0]:ids"}; my $sm = $secs{$d->[0]};
    for my $t (@{ $titles{$d->[0]} }) {
      my $sid = $ids->[$i]; $i++;
      $h .= qq(<li class="di-sec">$sm->{$sid}[0]. ) . esc($sm->{$sid}[1]) . '</li>' if $sm->{$sid} && keys(%$sm) > 1;
      $h .= qq(<li><a href="$href#s$i">) . esc($t) . '</a></li>';
    }
    $h .= "</ol></div>\n";
  }
  return "$h</details>\n";
}

my $missing = 0;
my %raw;  # "덱/장" → 슬라이드 원본(요약 PDF용)
my %only;  # 덱 → 설명 없이 슬라이드만 모은 목록(덱별 기획 요약 보기용)
my %count;
my @plan = grep { $_->[1] eq 'plan' } @DECKS;
for my $d (@DECKS) {
  my ($id, $group, $title, $short, $desc) = @$d;
  my $up = up_of($group);
  my $dir = "$root/src/decks/$id";
  my $json = slurp("$dir/deck.json");
  my ($order) = $json =~ /"order"\s*:\s*\[(.*?)\]/s or die "$id: order 없음";
  my @ids = $order =~ /"([^"]+)"/g;
  my @items;
  my $n = 0;
  my $sm = $secs{$id} || sections_of($dir);
  my $notes = 0;
  my $v5 = -e "$dir/deck.css" ? scoped_css(slurp("$dir/deck.css")) : '';
  my $frame = $v5 eq '' ? 'slide-frame' : 'slide-frame v5';
  for my $sid (@ids) {
    my $html = slurp("$dir/slides/$sid.html");
    my $aside = '';
    if ($html =~ s{<aside>(.*?)</aside>}{}s) { $aside = $1; $aside =~ s/^\s+|\s+$//g; }
    $raw{"$id/$sid"} = $html;
    $html =~ s{data-video="/_blob/([0-9a-f]{32})"}{
      if (exists $vid{$1}) { qq(data-video="${up}assets/video/$vid{$1}.mp4") }
      else { warn "$id/$sid: 영상 짝 없음 $1\n"; $missing++; 'data-video=""' }
    }ge;
    $html =~ s{/_blob/([0-9a-f]{32})}{
      if (exists $img{$1}) { "${up}assets/img/$img{$1}.webp" }
      else { warn "$id/$sid: 그림 짝 없음 $1\n"; $missing++; "" }
    }ge;
    $html =~ s/^\s+|\s+$//g;
    $n++;
    my $num = sprintf '%02d', $n;
    my $note_html = '';
    my $md_path = "$dir/notes/$sid.md";
    if (-e $md_path) {
      my ($head, $grid) = render_note(slurp($md_path), "$id/notes/$sid.md");
      # 핵심 한 줄은 늘 보이고, 칸으로 나눈 세부 설명은 펼쳐 볼 때만 보인다
      my $more = $grid eq '' ? '' : qq(<details class="n-more"><summary>자세히 보기</summary>\n$grid</details>);
      $note_html = qq(<div class="slide-note"><div class="n-head"><span class="num">$num</span><div class="n-lead">\n$head</div></div>\n$more</div>);
      $notes++;
    } elsif ($aside ne '') {
      # 발표자 노트: 첫 문장만 보이고 나머지는 펼쳐 볼 때만 보인다
      my ($first, $rest) = $aside =~ /^(.+?[.?!])\s+(.+)$/s ? ($1, $2) : ($aside, '');
      my $more = $rest eq '' ? '' : qq(<details class="n-more"><summary>자세히 보기</summary><div class="n-aside"><p>) . esc($rest) . '</p></div></details>';
      $note_html = qq(<div class="slide-note"><div class="n-head"><span class="num">$num</span><div class="n-lead"><p>) . esc($first) . qq(</p></div></div>$more</div>);
    }
    if ($sm->{$sid} && keys(%$sm) > 1) {
      my ($k, $desc) = @{ $sm->{$sid} };
      push @items, sprintf(qq(<div class="sec-head" id="part%d"><span class="sec-k">%02d</span><h2>%s</h2></div>), $k, $k, esc($desc));
    }
    push @items, qq(<div class="slide-item" id="s$n">\n<div class="$frame">\n$html\n</div>\n$note_html\n</div>);
    push @{ $only{$id} }, qq(<div class="slide-item" id="s$n">\n<div class="$frame">\n$html\n</div>\n</div>);
  }
  my $count = scalar @ids;
  $count{$id} = $count;

  my @same = grep { $_->[1] eq $group } @DECKS;
  my ($pos) = grep { $same[$_][0] eq $id } 0 .. $#same;
  my %first = (plan => '<a href="../">← 게임</a>', log => '<a href="../plan/">← 기획서</a>', study => '<a href="./">← 역기획서 목록</a>', talk => '<a href="./">← 고찰 목록</a>', fight => '<a href="./">← 전투 개요</a>');
  my %last = (plan => '<a href="../log/">작업 내역 →</a>', log => '<a href="../">게임 →</a>', study => '<a href="./">역기획서 목록 →</a>', talk => '<a href="./">고찰 목록 →</a>', fight => '<a href="rules.html">전투 규칙 →</a>');
  my $prev = $pos > 0 ? '<a href="' . link_to($d, $same[$pos - 1]) . "\">← $same[$pos - 1][2]</a>" : $first{$group};
  my $next = $pos < $#same ? '<a href="' . link_to($d, $same[$pos + 1]) . "\">$same[$pos + 1][2] →</a>" : $last{$group};
  my $eyebrow = $group eq 'plan' ? 'Edgerunners 기획서' : $group eq 'study' ? "역기획서 · $d->[6]" : $group eq 'talk' ? "고찰 · $d->[6]" : $group eq 'fight' ? 'Edgerunners 보스전 · 기획서' : 'Edgerunners';
  my $site = $group eq 'study' ? '장대규 역기획서' : $group eq 'talk' ? '장대규 고찰' : $group eq 'fight' ? 'Edgerunners 보스전' : 'Edgerunners';
  my $style = $v5 eq '' ? '' : "<style>\n$v5</style>\n";
  my $body = join("\n", @items);
  my ($open, $close, $pdf) = ('', '', '');
  if (is_er($group)) {
    $open = qq(<div class="plan-layout">\n) . doc_index($d) . qq(<div class="plan-main">);
    $close = "</div>\n</div>";
    # 개요 기획서는 전체 기획 요약(14장), 세부 기획서와 작업 내역은 그 덱의 슬라이드만 띄운다
    $pdf = $id eq 'overview'
      ? qq(\n<a class="btn ghost" href="summary.html">기획 요약 보기 · 14장</a>)
      : qq(\n<a class="btn ghost" href="@{[ summary_file($d) ]}">기획 요약 보기 · ${count}장</a>);
  }
  my $page = shell(
    main_class => is_er($group) ? 'wrap wide' : 'wrap',
    title => "$title · $site",
    desc => "$site $title. $desc",
    up => $up,
    nav => site_nav($up, $group eq 'study' ? 'analysis' : $group eq 'talk' ? 'essays' : $group eq 'fight' ? 'combat' : 'edgerunners'),
    head => qq(<link rel="stylesheet" href="${up}assets/css/deck.css">\n$style<script src="${up}assets/js/deck.js" defer></script>\n),
    tabs => is_er($group) ? tabs($group) : $group eq 'fight' ? combat_tabs('plan') : '',
    body => <<"HTML",
$open
<div class="deck-head" id="top">
<p class="eyebrow">$eyebrow</p>
<h1>$title</h1>
<p class="lead">$desc</p>
<div class="deck-tools">
<button class="btn" type="button" data-present="0">슬라이드 보기</button>$pdf
<span class="small">${count}장 · 슬라이드를 누르면 크게 보이고, 화살표 키로 넘길 수 있습니다</span>
</div>
</div>
<div class="slides">
$body
</div>
<nav class="deck-nav">$prev $next</nav>
$close
HTML
    tail => <<"HTML",
<div class="present" aria-modal="true" role="dialog">
<div class="stage"></div>
<div class="bar"><button class="prev" type="button">← 이전</button><span class="count"></span><button class="next" type="button">다음 →</button><button class="close" type="button">닫기 (Esc)</button></div>
</div>
HTML
  );
  my $out = page_path($d);
  (my $dir_out = $out) =~ s{/[^/]+$}{};
  mkdir "$root/$dir_out" unless -d "$root/$dir_out";
  spit("$root/$out", $page);
  print "$id: ${count}장, 설명 파일 ${notes}개 → $out\n";
}

# ── 옛 주소: plan/overview.html은 기획서 탭 첫 화면(plan/index.html)으로 보낸다 ──
spit("$root/edgerunners/plan/overview.html", <<'HTML');
<!doctype html>
<html lang="ko"><head><meta charset="utf-8"><title>개요 기획서 · Edgerunners</title>
<meta http-equiv="refresh" content="0; url=./">
<link rel="canonical" href="./">
<script>location.replace("./" + location.hash);</script>
</head><body><a href="./">개요 기획서로 이동</a></body></html>
HTML

# ── 요약 PDF용 페이지(edgerunners/summary.html). PDF는 tools/make_pdf.js가 이 페이지를 인쇄해 만든다 ──
my @SUMMARY = qw(overview/cover overview/overview overview/fun overview/loop overview/build overview/combat
  system/parts combat/timing level/flow level/curriculum growth/keep growth/loop process/timeline process/playtest);
my $pages = '';
for my $k (@SUMMARY) {
  my $h = $raw{$k} // die "요약: $k 없음\n";
  $h =~ s{/_blob/([0-9a-f]{32})}{ exists $img{$1} ? "../assets/img/$img{$1}.webp" : "" }ge;
  $pages .= qq(<div class="slide-frame">\n$h\n</div>\n);
}
spit("$root/edgerunners/summary.html", <<"HTML");
<!doctype html>
<html lang="ko">
<head>
<meta charset="utf-8">
<title>Edgerunners 기획 요약</title>
<meta name="robots" content="noindex">
<link rel="stylesheet" href="../assets/css/site.css">
<link rel="stylesheet" href="../assets/css/deck.css">
<script src="../assets/js/deck.js" defer></script>
<style>
  \@page { size: 1920px 1080px; margin: 0; }
  html, body { height: auto; overflow: visible; background: #FFFFFF; }
  .slide-frame { width: 1920px; height: 1080px; aspect-ratio: auto; border: 0; border-radius: 0; box-shadow: none; break-after: page; }
  /* 원래 덱의 쪽 번호는 요약에서 순서가 맞지 않으므로 감춘다 */
  .slide-frame section > p[style*="right:128px"][style*="bottom:64px"] { display: none; }
</style>
</head>
<body>
$pages</body>
</html>
HTML
print 'summary.html: ' . scalar(@SUMMARY) . "장\n";

# ── 기획 요약 보기(edgerunners/plan/summary.html): 같은 14장을 슬라이드 보기로. 열면 바로 발표 모드가 켜지고 ←/→, Esc가 동작한다 ──
{
  my $items = ''; my $k = 0;
  for my $key (@SUMMARY) {
    my $h = $raw{$key};
    $h =~ s{/_blob/([0-9a-f]{32})}{ exists $img{$1} ? "../../assets/img/$img{$1}.webp" : "" }ge;
    $k++;
    my ($deck) = split m{/}, $key;
    my ($dd) = grep { $_->[0] eq $deck } @DECKS;
    $items .= qq(<div class="slide-item" id="s$k">\n<div class="slide-frame">\n$h\n</div>\n<p class="sum-src">$dd->[2]</p>\n</div>\n);
  }
  my $ov = (grep { $_->[0] eq 'overview' } @DECKS)[0];
  spit("$root/edgerunners/plan/summary.html", shell(
    title => '기획 요약 · Edgerunners',
    desc => 'Edgerunners 기획서 핵심 14장 요약.',
    main_class => 'wrap wide',
    head => qq(<link rel="stylesheet" href="../../assets/css/deck.css">\n<script src="../../assets/js/deck.js" defer></script>\n<style>.sum-src{font-size:13px;color:var(--ink-4);margin:0;}</style>\n),
    tabs => tabs('plan'),
    body => qq(<div class="plan-layout">\n) . doc_index(['summary', 'plan', '기획 요약', '기획 요약']) . qq(<div class="plan-main">
<div class="deck-head" id="top">
<p class="eyebrow">Edgerunners 기획서</p>
<h1>기획 요약</h1>
<p class="lead">개요 기획서와 세부 기획서에서 핵심 14장을 골랐습니다.</p>
<div class="deck-tools">
<button class="btn" type="button" data-present="0">슬라이드 보기</button>
<a class="btn ghost" href="../../assets/pdf/edgerunners_summary.pdf" download>PDF 내려받기</a>
<span class="small">14장 · ←/→ 키로 넘기고 Esc로 닫습니다</span>
</div>
</div>
<div class="slides">
$items</div>
</div>
</div>),
    tail => qq(<div class="present" aria-modal="true" role="dialog">
<div class="stage"></div>
<div class="bar"><button class="prev" type="button">← 이전</button><span class="count"></span><button class="next" type="button">다음 →</button><button class="close" type="button">닫기 (Esc)</button></div>
</div>
<script>document.addEventListener("DOMContentLoaded", function () { setTimeout(function () { var b = document.querySelector("[data-present]"); if (b && !location.hash) b.click(); }, 60); });</script>
),
  ));
  print "plan/summary.html: 기획 요약 보기\n";
}


# ── 덱별 기획 요약 보기: 세부 기획서와 작업 내역의 슬라이드만 설명 없이 모아 바로 발표 모드로 연다 ──
for my $d (grep { is_er($_->[1]) && $_->[0] ne 'overview' } @DECKS) {
  my ($id, $group, $title) = @$d;
  my $n = $count{$id};
  my $items = join("\n", @{ $only{$id} });
  my $back = $group eq 'log' ? './' : "$id.html";
  my $all = $group eq 'log' ? '../plan/summary.html' : 'summary.html';
  spit("$root/edgerunners/$group/" . summary_file($d), shell(
    title => "$title 요약 · Edgerunners",
    desc => "Edgerunners $title 슬라이드 ${n}장.",
    main_class => 'wrap wide',
    head => qq(<link rel="stylesheet" href="../../assets/css/deck.css">\n<script src="../../assets/js/deck.js" defer></script>\n),
    tabs => tabs($group),
    body => qq(<div class="plan-layout">\n) . doc_index($d) . qq(<div class="plan-main">
<div class="deck-head" id="top">
<p class="eyebrow">Edgerunners 기획서</p>
<h1>${title} 요약</h1>
<p class="lead">${title}의 슬라이드 ${n}장만 모았습니다. 장별 설명은 기획서 본문에서 볼 수 있습니다.</p>
<div class="deck-tools">
<button class="btn" type="button" data-present="0">슬라이드 보기</button>
<a class="btn ghost" href="$back">설명과 함께 보기</a>
<a class="btn ghost" href="$all">전체 기획 요약 · 14장</a>
<span class="small">${n}장 · ←/→ 키로 넘기고 Esc로 닫습니다</span>
</div>
</div>
<div class="slides">
$items
</div>
</div>
</div>),
    tail => qq(<div class="present" aria-modal="true" role="dialog">
<div class="stage"></div>
<div class="bar"><button class="prev" type="button">← 이전</button><span class="count"></span><button class="next" type="button">다음 →</button><button class="close" type="button">닫기 (Esc)</button></div>
</div>
<script>document.addEventListener("DOMContentLoaded", function () { setTimeout(function () { var b = document.querySelector("[data-present]"); if (b && !location.hash) b.click(); }, 60); });</script>
),
  ));
  print "$group/" . summary_file($d) . ": ${n}장 요약 보기\n";
}

# ── 역기획서 목록 ──
my @study = grep { $_->[1] eq 'study' } @DECKS;
my $scards = '';
for my $d (@study) {
  $scards .= qq(<a class="card deck-card" href="$d->[0].html">\n<img src="../assets/img/$d->[5].webp" alt="">\n)
    . qq(<div class="body"><span class="num">$d->[6]</span><h3>$d->[3]</h3><p>$d->[4]</p><span class="count">$count{$d->[0]}장</span></div>\n</a>\n);
}
spit("$root/analysis/index.html", shell(
  title => '장대규 · 역기획서',
  desc => '게임 기획 역기획서. ' . join(', ', map { $_->[2] } @study) . '.',
  up => '../',
  nav => site_nav('../', 'analysis'),
  head => <<'HTML',
<style>
  .plan-head { padding: 40px 0 8px; }
  .plan-head h1 { font-size: 46px; margin: 8px 0 12px; }
  .decks { padding: 32px 0 72px; }
  .deck-card { display: flex; flex-direction: column; color: var(--ink); transition: border-color 0.15s, transform 0.15s; }
  .deck-card:hover { text-decoration: none; border-color: var(--ink-3); transform: translateY(-2px); }
  .deck-card img { width: 100%; aspect-ratio: 16 / 9; object-fit: cover; background: var(--dark); }
  .deck-card .body { display: flex; flex-direction: column; gap: 6px; }
  .deck-card .num { font-family: var(--semi); font-size: 13px; color: var(--accent); }
  .deck-card p { color: var(--ink-3); font-size: 15px; }
  .deck-card .count { font-size: 13px; color: var(--ink-4); margin-top: 4px; }
</style>
HTML
  tabs => '',
  body => <<"HTML",
<div class="plan-head">
<p class="eyebrow">역기획서</p>
<h1>역기획서</h1>
<p class="lead">출시된 게임의 레벨과 시스템을 기획자 관점에서 다시 설계한 문서입니다.<br>구조마다 설계 목표와 수치 · 배치 근거를 정리하고, 문제가 있는 구간에는 보완 기획을 붙였습니다.</p>
</div>
<div class="grid two decks">
$scards</div>
HTML
  tail => '',
));
print 'analysis/index.html: 역기획서 ' . scalar(@study) . "개\n";
# ── 고찰 — 짧은 칼럼. 본문은 src/essays/<id>.html, 연재 순서는 이 배열 순서 ──
# [id, 게임, 제목, 부제, 날짜, 카드 그림, 카드 소개, [문제, 원인, 제안]]
my @ESSAYS = (
  ['pragmata', '프래그마타', '프래그마타 레벨 디자인 고찰', '다시 찾아가는 이유는 긴박함과 맞물리는가', '2026.10.05', 'pragmata_keyart',
   '최종 보스전 직전에도 평소와 같은 셸터와 후반부 수집이 서사의 긴박함과 어긋나는 이유를 짚고, 구조는 두고 동기와 연출을 바꾸는 다섯 가지를 제안했습니다.',
   ['휴고가 죽어 가는 가장 긴박한 후반부에, 레벨 구조는 이전 지역을 천천히 돌며 수집하도록 유도한다.',
    '게이팅 자체가 아니라, 재방문 동기와 최종 보스전 직전 셸터의 연출이 위기 상황을 반영하지 않는다.',
    '구조는 유지하고 재방문을 메인 경로 · 위기 대응과 연결하며, 최종 셸터를 결전 전용 연출로 바꾼다.']],
  ['yeonun', '연운', '연운 월드 디자인 고찰', '세계의 상태는 어디까지 반영되어야 하는가', '2026.10.22', 'wwm_keyart',
   '1장 이후 같은 NPC가 평소 대화에서는 주인공을 낯선 사람으로, 서브퀘스트에서는 소당주로 대하는 모순의 원인을 짚고, 적은 비용으로 바로잡는 방법 세 가지를 제안했습니다.',
   ['1장 이후 약방 NPC는 평소 대화에서 주인공을 낯선 사람으로 대하지만, 서브퀘스트에서는 1장과 관계없이 소당주로 대한다.',
    '평소 대화만 1장 완료 여부를 확인하고, 서브퀘스트는 상태 확인 없이 한 가지 버전으로 남았다.',
    '호칭과 첫 대사만 분기하고, 고향의 주요 인물 한두 명에게는 예외를 이야기 안에서 설명한다.']],
);
my $SERIES = '세계의 상태와 서사';

for my $i (0 .. $#ESSAYS) {
  my $e = $ESSAYS[$i];
  my ($id, $game, $title, $sub, $date, $img, $card, $sum) = @$e;
  my $body = slurp("$root/src/essays/$id.html");
  my ($prev, $next) = ($i > 0 ? $ESSAYS[$i - 1] : undef, $i < $#ESSAYS ? $ESSAYS[$i + 1] : undef);
  my $pn = ($prev ? qq(<a href="$prev->[0].html"><em>← 이전 글 · ${\ ($i)}편</em><b>$prev->[2]: $prev->[3]</b></a>) : '<span>시리즈의 첫 글입니다</span>')
         . ($next ? qq(<a class="next" href="$next->[0].html"><em>다음 글 · ${\ ($i + 2)}편 →</em><b>$next->[2]: $next->[3]</b></a>) : '<span class="next">연재의 최신 글입니다</span>');
  my $n = $i + 1; my $total = scalar @ESSAYS;
  spit("$root/essays/$id.html", shell(
    title => "$title: $sub · 장대규",
    desc => "$title. $sub $card",
    up => '../',
    main_class => 'wrap',
    nav => site_nav('../', 'essays'),
    head => '',
    tabs => '',
    body => <<"HTML",
<article class="essay">
<header class="essay-head">
<p class="eyebrow">고찰 · $game</p>
<h1>$title</h1>
<p class="subtitle">$sub</p>
<p class="meta">$date · 장대규 · 연재 「$SERIES」 ${n}편</p>
</header>
<dl class="essay-sum">
<div><dt>문제</dt><dd>$sum->[0]</dd></div>
<div><dt>원인</dt><dd>$sum->[1]</dd></div>
<div><dt>제안</dt><dd>$sum->[2]</dd></div>
</dl>
<div class="essay-body">
$body</div>
<nav class="essay-series" aria-label="연재">
<p class="label">연재 「$SERIES」 · 전 ${total}편</p>
<div class="pn">$pn</div>
<div class="btn-row" style="margin-top:18px"><a class="btn ghost" href="./">고찰 목록</a></div>
</nav>
</article>
HTML
    tail => '',
  ));
  print "essays/$id.html: $title\n";
}

my $ecards = '';
for my $i (0 .. $#ESSAYS) {
  my $e = $ESSAYS[$i]; my $n = $i + 1;
  $ecards .= qq(<a class="card deck-card" href="$e->[0].html">\n<img src="../assets/img/$e->[5].webp" alt="">\n)
    . qq(<div class="body"><span class="num">$e->[1] · ${n}편 · $e->[4]</span><h3>$e->[2]</h3><p class="q">$e->[3]</p><p>$e->[6]</p></div>\n</a>\n);
}
# 발표 자료 덱 카드. 연재 글 아래에 따로 묶는다
my @talk = grep { $_->[1] eq 'talk' } @DECKS;
my $tcards = '';
for my $d (@talk) {
  $tcards .= qq(<a class="card deck-card" href="$d->[0].html">\n<img src="../assets/img/$d->[5].webp" alt="">\n)
    . qq(<div class="body"><span class="num">$d->[6] · $d->[7]</span><h3>$d->[3]</h3><p class="q">$d->[8]</p><p>$d->[4]</p><span class="count">$count{$d->[0]}장</span></div>\n</a>\n);
}
my $talks = $tcards eq '' ? '' : qq(<p class="series-label">발표 자료 — 게임의 재미와 전투의 손맛을 어떻게 정의하고 분석했는가</p>\n<div class="grid two decks">\n$tcards</div>\n);
spit("$root/essays/index.html", shell(
  title => '장대규 · 고찰',
  desc => '게임 기획 고찰. ' . join(', ', (map { "$_->[2]: $_->[3]" } @ESSAYS), (map { "발표 자료 $_->[3]" } @talk)) . '.',
  up => '../',
  nav => site_nav('../', 'essays'),
  head => <<'HTML',
<style>
  .plan-head { padding: 40px 0 8px; }
  .plan-head h1 { font-size: 46px; margin: 8px 0 12px; }
  .series-label { margin-top: 28px; font-family: var(--semi); font-size: 15px; color: var(--ink-3); }
  .decks { padding: 14px 0 24px; }
  .decks:last-child { padding-bottom: 72px; }
  .deck-card { display: flex; flex-direction: column; color: var(--ink); transition: border-color 0.15s, transform 0.15s; }
  .deck-card:hover { text-decoration: none; border-color: var(--ink-3); transform: translateY(-2px); }
  .deck-card img { width: 100%; aspect-ratio: 16 / 9; object-fit: cover; background: var(--dark); }
  .deck-card .body { display: flex; flex-direction: column; gap: 6px; }
  .deck-card .num { font-family: var(--semi); font-size: 13px; color: var(--accent); }
  .deck-card .count { font-size: 13px; color: var(--ink-4); margin-top: 4px; }
  .deck-card .q { font-family: var(--semi); color: var(--ink-2); font-size: 16px; }
  .deck-card p { color: var(--ink-3); font-size: 15px; }
</style>
HTML
  tabs => '',
  body => <<"HTML",
<div class="plan-head">
<p class="eyebrow">고찰</p>
<h1>고찰</h1>
<p class="lead">직접 플레이한 게임에서 레벨과 월드가 서사와 어긋나는 지점을 짚은 짧은 글입니다.<br>문제가 구조에 있는지, 그 위의 동기와 연출에 있는지 나눠 보고 바로잡을 방법을 제안했습니다.</p>
<p class="series-label">연재 「$SERIES」 — 세계가 이야기만큼 바뀌는가, 바뀐 것을 일관되게 지키는가</p>
</div>
<div class="grid two decks">
$ecards</div>
$talks
HTML
  tail => '',
));
print 'essays/index.html: 고찰 ' . scalar(@ESSAYS) . '편, 발표 자료 ' . scalar(@talk) . "개\n";
die "짝이 없는 그림 · 영상 ${missing}개 — tools/images.tsv · tools/videos.tsv에 넣을 것\n" if $missing;
