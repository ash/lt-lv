#!/usr/bin/env raku
# Writes docs/rules.html. Every example is run through the converter, and the
# ending tables are read from the module, so the page cannot drift from it.
# Print it to PDF with:  docs/make-pdf
use lib $?FILE.IO.parent(2).add('lib').Str;
use Lingua::LtLv;

my $module = $?FILE.IO.parent(2).add('lib/Lingua/LtLv.rakumod').slurp;
my %ending;
{
    my $table = $module.split('my %ending =')[1].split(';')[0];
    for $table.comb(/ "'" <-[']>+ "'" \s* '=>' \s* "'" <-[']>* "'" /) {
        my @p = .comb(/ "'" <-[']>* "'" /).map(*.substr(1, *-1));
        %ending{@p[0]} = @p[1];
    }
}

sub lt($w) { "<span class=lt lang=lt>$w\</span>" }
sub lv($w) { "<span class=lv lang=lv>$w\</span>" }

# "širdis/sirds" shows the real Latvian word when the rules miss it
sub example($spec) {
    my ($w, $real) = $spec.split('/');
    my $got = by-rules($w);
    note "check: $w -> $got" if !$real && %*ENV<CHECK>;
    '<span class=ex>' ~ lt($w) ~ ' <i class=ar>→</i> ' ~ lv($got)
        ~ ($real && $real ne $got ?? " <span class=real>({$real})\</span>" !! '') ~ '</span>'
}

# How well each rule is supported by the sources listed on the last page
my %status = law => 'Sound law', spell => 'Spelling', kin => 'Related',
    swap => 'Substitution', open => 'Unconfirmed';
my %count;
sub status($s) { "<td class='st $s'>{%status{$s} // die "No status '$s'"}\</td>" }

my $n = 0;
sub rule($status, $from, $to, $when, *@examples) {
    $n++; %count{$status}++;
    qq:to/HTML/;
    <tr><td class=n>$n\</td><td class=map>{lt($from)} <i class=ar>→</i> {lv($to)}</td>{status($status)}
    <td class=when>$when\</td><td class=exs>{@examples.map(&example).join(' ')}</td></tr>
    HTML
}
sub rules($title, $lead, *@rows, :$wide) {
    qq:to/HTML/;
    <section class=keep><h2>$title\</h2><p>$lead\</p>
    <table class="rules {$wide ?? "wide" !! ""}">{@rows.join}</table></section>
    HTML
}

# A leading ! marks an ending that no sound change explains
sub ending($cell) {
    return '<td>–</td>' unless $cell;
    my $swap = $cell.starts-with('!');
    my $e = $swap ?? $cell.substr(1) !! $cell;
    my $to = $e eq 's' ?? 's' !! %ending{$e} // die "No ending '$e' in the module";
    $to = $to eq '' ?? '∅' !! '-' ~ $to.subst('J', '<b class=soft>’</b>');
    "<td>{lt("-$e")} <i class=ar>→</i> {lv($to)}{$swap ?? ' <i class=ne>≠</i>' !! ''}</td>"
}
sub paradigm(@heads, @labels, **@columns) {
    '<table class=grid><tr><th style="width:26mm"></th>' ~ @heads.map({ "<th>$_\</th>" }).join ~ '</tr>'
    ~ (^@labels).map(-> $i {
        "<tr><th>{@labels[$i]}</th>" ~ @columns.map({ ending(.[$i]) }).join ~ '</tr>'
    }).join ~ '</table>'
}

my $consonants = rules 'Consonants',
    'Where Lithuanian has <i>š</i> and <i>ž</i>, Latvian has <i>s</i> and <i>z</i>: each language changed the same older sounds in its own way. Latvian also softened <i>k</i> and <i>g</i>, which Lithuanian kept.',
    rule('law', 'k', 'c',  'before e, ę, ė, i, y, į', <kelti kepti akis/acs>),
    rule('law', 'g', 'dz', 'before e, ę, ė, i, y, į', <gerti gyvas gimti>),
    rule('law', 'š', 's',  'everywhere', <šimtas šiltas širdis/sirds>),
    rule('law', 'ž', 'z',  'everywhere, except in dž', <žiema žemė ežeras>),
    rule('law', 'dž', 'ž', 'everywhere', <briedžiai>),
    rule('law', 'č', 'š',  'everywhere', <pačių bičių>);

my $vowels = rules 'Vowels',
    'Rule 7 has to run before 8, 9 and 13. Otherwise the new <i>o</i> they produce would turn into <i>ā</i> as well. Historically rule 7 goes the other way: Latvian kept the old <i>ā</i>, and Lithuanian changed it to <i>o</i>.',
    rule('law', 'o', 'ā',  'except in uo', <brolis stovėti koja>),
    rule('spell', 'uo', 'o', 'everywhere', <duoti puodas uoga>),
    rule('law', 'an', 'o', 'before a consonant*', <ranka langas žambas>),
    rule('law', 'en', 'ie', 'before a consonant*', <penki lenkti tempti>),
    rule('law', 'in', 'ī', 'before a consonant*', <minkštas>),
    rule('law', 'un', 'ū', 'before a consonant*', <jungas>),
    rule('law', 'ą', 'o',  'everywhere', <ąžuolas žąsis/zoss>),
    rule('law', 'ę', 'ie', 'everywhere', <kęsti>),
    rule('spell', 'į, y', 'ī', 'except the prefix į-', <rytas gyvas>),
    rule('spell', 'ų', 'ū',  'everywhere', <siųsti/sūtīt>),
    rule('spell', 'ė', 'ē',  'inside a word', <tėvas sėti>);

my $soft = rules :wide, 'The soft i',
    'Before <i>a, o, u, ą, ų</i>, a Lithuanian <i>i</i> is not a vowel. It only marks the consonant before it as soft. Latvian shows this on the consonant itself.',
    rule('spell', 'li, ni', 'ļ, ņ', 'before a back vowel', <brolio žinia kelias>),
    rule('law', 'si, ši, ti', 'š', 'before a back vowel', <siūti>),
    rule('law', 'zi, ži, di', 'ž', 'before a back vowel', <ežių briedžių>),
    rule('spell', 'pi, bi, mi, vi', 'pj, bj, mj, vj', 'before a back vowel', <upių>);

my $prefixes = rules :wide, 'Prefixes',
    'Swap the prefix, then convert the rest as usual. The prefixes <i>ap-, at-, pa-</i> and <i>ne-</i> are the same in both languages.',
    rule('kin', 'į-', 'ie-',  'at the start of a word', <įnešti>),
    rule('kin', 'iš-', 'iz-', 'at the start of a word', <išnešti>),
    rule('kin', 'nu-', 'no-', 'before a consonant', <nunešti>),
    rule('open', 'per-', 'pār-', 'at the start of a word', <pernešti>),
    rule('kin', 'pri-', 'pie-', 'before a consonant', <prinešti>),
    rule('open', 'su-, są-', 'sa-', 'su- before a consonant', <sunešti sąrašas/saraksts>),
    rule('kin', 'už-', 'aiz-', 'at the start of a word', <užaugti>),
    rule('kin', 'prefix + si', '-ties, -ās …', 'moves to the end', <atsikelti>);

my @case = <Nominative Genitive Dative Accusative Instrumental Locative>;
my $nouns = paradigm(
    ['Masculine <br>-as', 'Masculine <br>-is, -ys', 'Feminine <br>-a', 'Feminine <br>-ė', 'Feminine <br>-is'], @case,
    <as o !ui ą u !e>, <is io !iui į iu yje>, ['a', 'os', '', 'ą', 'a', 'oje'],
    <ė ės ei ę e ėje>.map({ $_ eq 'e' ?? '' !! $_ }).List, ['is', 'ies', '', 'į', '!imi', 'yje']);
my $nouns-pl = paradigm(
    ['Masculine <br>-as', 'Masculine <br>-is, -ys', 'Feminine <br>-a', 'Feminine <br>-ė', 'Feminine <br>-is'], @case,
    <ai ų !ams us !ais uose>, <iai ių !iams ius !iais iuose>, ['os', 'ų', 'oms', '', '!omis', 'ose'],
    <ės ių ėms es !ėmis ėse>, <ys ių ims is !imis yse>);

my $verbs = paradigm(
    ['Present <br>-a', 'Present <br>-o', 'Past <br>-o', 'Past <br>-ė', 'Future', 'Conditional'],
    ['I', 'you (sing.)', 'he, she, they', 'we', 'you (pl.)'],
    <u i a ame ate>, <au ai o ome ote>, <au ai o ome ote>, <iau ei ė !ėme !ėte>,
    ['siu', 'si', 's', 'sime', '!site'], <!čiau !tum tų !tume !tumėte>);

sub suffix($status, $from, $to, $what, *@ex) {
    %count{$status}++;
    "<tr><td class=map>{lt($from)} <i class=ar>→</i> {lv($to)}</td>{status($status)}<td class=when>$what\</td><td class=exs>{@ex.map(&example).join(' ')}</td></tr>"
}
my $suffixes = '<table class="rules mid">' ~ (
    suffix('kin', '-ti', '-t', 'infinitive', <kelti>),
    suffix('kin', '-uoti, -auti', '-ot', 'infinitive', <keliauti>),
    suffix('open', '-inti', '-ināt', 'infinitive', <auginti>),
    suffix('swap', '-avo', '-oja', 'past of -auti, -uoti', <keliavo>),
    suffix('law', '-ant', '-ot', '“while doing”', <nešant>),
    suffix('open', '-antis', '-ošs', '“doing”', <augantis>),
    suffix('swap', '-imas', '-šana', 'noun from a verb', <gimimas>),
    suffix('swap', '-ymas', '-īšana', 'noun from a verb', 'rašymas/rakstīšana'),
    suffix('kin', '-ininkas', '-inieks', 'person', <darbininkas>),
    suffix('kin', '-ybė', '-ība', 'abstract noun', 'galimybė/iespēja'),
    suffix('kin', '-ingas', '-īgs', 'adjective', <laimingas>),
    suffix('kin', '-iškai', '-iski', 'adverb', <lietuviškai>),
    suffix('swap', '-esnis', '-āks', 'comparative', 'gražesnis/skaistāks'),
    suffix('swap', '-iausias', '-ākais', 'superlative', 'gražiausias/skaistākais'),
).join ~ '</table>';

my $borrowed = '<div class=pairs>' ~ <variantas regionas energija informacija fabrikas geografija/ģeogrāfija>.map(&example).join ~ '</div>';

# The dictionary's answer must be what the converter really prints
sub friend($w, $looks, $means) {
    my $got = lt-to-lv($w);
    die "$w gives $got, not $means" unless $got eq $means;
    "<tr><td>{lt($w)}</td><td>$looks\</td><td>{lv($means)}</td></tr>"
}
my @friends =
    friend('ir', 'ir', 'un'),            friend('už', 'uz', 'aiz'),
    friend('ar', 'ar', 'vai'),           friend('jos', 'jūs', 'viņas'),
    friend('labai', 'labi', 'ļoti'),     friend('kad', 'kad', 'ka'),
    friend('kai', 'kā', 'kad'),          friend('nes', 'nes', 'jo'),
    friend('kartą', 'kārtu', 'reiz'),    friend('miestas', 'miests', 'pilsēta'),
    friend('kaimas', 'kaimiņš', 'ciems'), friend('gatvė', 'gatve', 'iela'),
    friend('rytai', 'rīti', 'austrumi'), friend('vakarai', 'vakari', 'rietumi'),
    friend('klausti', 'klausīt', 'jautāt'), friend('vadinti', 'vadīt', 'saukt'),
    friend('parašyti', 'parakstīt', 'uzrakstīt'), friend('pamatyti', 'paredzēt', 'ieraudzīt');
sub friends(@rows) { '<table class=friends><tr><th>Lithuanian</th><th>Looks like</th><th>Means</th></tr>' ~ @rows.join ~ '</table>' }

my $sentence = 'Mano brolis gyvena prie ežero';
my $sentence-lv = lt-to-lv($sentence);

$?FILE.IO.parent.add('rules.html').spurt: qq:to/HTML/;
<!DOCTYPE html>
<html lang=en><meta charset=utf-8><title>Lithuanian to Latvian: the conversion rules</title>
<style>
@page \{ size: A4; margin: 17mm 17mm 18mm; @bottom-left \{ content: "Lithuanian to Latvian: the conversion rules"; font: 8pt "PT Sans"; color: #666; } @bottom-right \{ content: counter(page) " / " counter(pages); font: 8pt "PT Sans"; color: #666; } }
* \{ box-sizing: border-box; }
body \{ margin: 0; font: 9.6pt/1.42 "PT Sans", sans-serif; color: #1d1f21; }
h1 \{ font: bold 25pt/1.1 "PT Serif", serif; margin: 0 0 3mm; }
h2 \{ font: bold 14pt/1.2 "PT Serif", serif; margin: 7mm 0 1mm; break-after: avoid; }
h3 \{ font: bold 9.6pt/1.3 "PT Sans"; margin: 3.5mm 0 1mm; break-after: avoid; }
p \{ margin: 0 0 2.2mm; max-width: 150mm; }
.lt, .lv \{ font-family: "PT Serif", serif; font-size: 1.06em; }
.lt \{ color: #00603a; } .lv \{ color: #9b1c36; font-weight: bold; }
.ar \{ color: #777; font-style: normal; font-family: "PT Sans"; }
.key \{ border-top: .6pt solid #1d1f21; border-bottom: .6pt solid #bbb; padding: 2.5mm 0; margin: 4mm 0 0; }
.key p \{ margin: 0; max-width: none; } .key .big \{ font-size: 14pt; margin-bottom: 1.2mm; }
ol.steps \{ margin: 0; padding-left: 5mm; max-width: 158mm; } ol.steps li \{ margin-bottom: 1mm; }
table \{ border-collapse: collapse; width: 100%; } td, th \{ vertical-align: baseline; text-align: left; }
tr \{ break-inside: avoid; }
.rules \{ table-layout: fixed; } .rules td \{ border-top: .5pt solid #d5d5d5; padding: .7mm 2.5mm .7mm 0; line-height: 13.5pt; }
.rules .n \{ width: 7mm; color: #666; font-size: 8.4pt; font-variant-numeric: tabular-nums; }
.rules .map \{ width: 27mm; white-space: nowrap; font-size: 11pt; } .mid .map \{ width: 42mm !important; } .wide .map \{ width: 56mm !important; } .rules .when \{ width: 36mm; color: #444; } .mid .when \{ width: 36mm; }
.rules .st \{ width: 22mm; font-size: 8.6pt; color: #333; } .rules .swap, .ne \{ color: #8a4b00; } .rules .open \{ color: #8a4b00; font-style: italic; } .rules .law \{ font-weight: bold; }
.ne \{ font-style: normal; font-size: .9em; } .legend .num \{ width: 12mm; text-align: right; font-variant-numeric: tabular-nums; }
ul.steps \{ margin: 0; padding-left: 5mm; max-width: 165mm; } ul.steps li \{ margin-bottom: 1.2mm; } ul.steps .ex \{ margin-right: 0; } .src \{ font-size: 8.8pt; } a \{ color: #1a4f8a; text-decoration: none; }
.ex \{ white-space: nowrap; margin-right: 3mm; display: inline-block; } .real \{ color: #555; font-family: "PT Serif", serif; font-style: italic; }
.grid \{ table-layout: fixed; font-size: 9.2pt; break-inside: avoid; } .grid td, .grid th \{ border-top: .5pt solid #d5d5d5; padding: .95mm 2mm .95mm 0; white-space: nowrap; }
.grid tr:first-child th \{ border-top: 0; vertical-align: bottom; line-height: 1.25; } .grid th \{ font-weight: normal; color: #444; } .soft \{ color: #1d1f21; }
.friends \{ break-inside: avoid; } .friends td, .friends th \{ border-top: .5pt solid #d5d5d5; padding: 1mm 2mm 1mm 0; } .friends th \{ border-top: 0; font-weight: normal; color: #444; }
.friends td:nth-child(2) \{ font-family: "PT Serif", serif; font-style: italic; color: #555; }
.two \{ display: grid; grid-template-columns: 1fr 1fr; gap: 10mm; }
.pairs .ex \{ margin: 0 6mm 1mm 0; } .note \{ font-size: 8.6pt; color: #555; margin-top: 1.5mm; }
.trace td \{ padding: .8mm 4mm .8mm 0; border-top: .5pt solid #d5d5d5; } .trace td:first-child \{ width: 58mm; color: #444; } .trace td + td \{ font-family: "PT Serif", serif; }
.keep \{ break-inside: avoid; }
</style>
<h1>Lithuanian to Latvian:<br>the conversion rules</h1>
<p>These rules turn a Lithuanian word into something a Latvian reader can recognise. Some follow real sound changes, others only swap one form for another, and each is marked with its status. The result is a reading aid, not a translation.</p>
<div class=key><p class=big>{lt($sentence)} <span class=ar>→</span> {lv($sentence-lv)}</p>
<p>{lt('Lithuanian')} is green. {lv('Converted text')} is bold red. Where the rules give a wrong word, the real Latvian one follows in brackets: <span class=real>(sirds)</span>.</p></div>

<section class=keep><h2>What the status means</h2>
<table class="rules legend">
<tr>{status('law')}<td>A regular sound change, confirmed in the sources. It can still have exceptions.</td><td class=num>{%count<law>}</td></tr>
<tr>{status('spell')}<td>Nearly the same sound in both languages, written differently.</td><td class=num>{%count<spell>}</td></tr>
<tr>{status('kin')}<td>A prefix or suffix with a common origin, but not always changed by regular sound laws.</td><td class=num>{%count<kin>}</td></tr>
<tr>{status('swap')}<td>Same job, different form. No sound change leads from one to the other. In the ending tables: <i class=ne>≠</i></td><td class=num>{%count<swap>}</td></tr>
<tr>{status('open')}<td>Works in practice, but no source was found for the link.</td><td class=num>{%count<open>}</td></tr>
</table>
<p class=note>The number is how many of the 29 numbered rules and 14 suffixes have that status.</p></section>

<section><h2>How a word is converted</h2>
<ol class=steps>
<li><b>Look it up.</b> If the word is in the dictionary, use that and stop. This catches false friends and words with no Latvian relative.</li>
<li><b>Cut off the ending.</b> The longest ending in the tables wins. Replace it with the Latvian one.</li>
<li><b>Convert the stem</b> with the numbered sound rules: prefixes first (22–29), then the soft i (18–21), consonants (1–6) and vowels (7–17).</li>
<li><b>Join them.</b> A soft ending changes the last consonant of the stem.</li>
</ol>
<p class=note>This order makes the program work. It is not the order in which the changes happened.</p>
<h3>For example</h3>
<table class=trace>
<tr><td>Lithuanian word</td><td>{lt('ąžuolas')}</td></tr>
<tr><td>Cut the ending: -as → -s</td><td>ąžuol + s</td></tr>
<tr><td>Rule 4: ž → z</td><td>ązuol + s</td></tr>
<tr><td>Rule 8: uo → o</td><td>ązol + s</td></tr>
<tr><td>Rule 13: ą → o</td><td>ozol + s</td></tr>
<tr><td>Join</td><td>{lv(by-rules('ąžuolas'))} <span class=real>“oak”, the real Latvian word</span></td></tr>
</table></section>

$consonants
$vowels
<p class=note>* A consonant here means b, c, č, d, g, k, p, s, š, t, z or ž. Before l, m, n, r, v and j nothing changes. Likewise <i>am</i> and <i>em</i> change before b and p, as in {lt('žambas')} and {lt('tempti')}.</p>
$soft
$prefixes

<section class=keep><h2>Noun endings</h2>
<p>The sign <b class=soft>’</b> means the ending softens the consonant before it: {lt('brol-io')} <span class=ar>→</span> {lv('brāļ-a')}. A dash marks a form that looks the same as a more common one, so the program cannot tell it apart.</p>
<p>Many of these pairs reflect one change: Latvian shortened old long vowels and diphthongs in endings. The sign <i class=ne>≠</i> marks a substitution. Unmarked endings have not been checked one by one.</p>
<h3>Singular</h3>$nouns
<h3>Plural</h3>{$nouns-pl}</section>

<section class=keep><h2>Verb endings</h2>
<p>Lithuanian, like Latvian, uses one form for <i>he, she</i> and <i>they</i>. Latvian also has a single conditional form for every person. Again, <i class=ne>≠</i> marks a substitution, and unmarked endings have not been checked one by one.</p>
{$verbs}</section>

<section class=keep><h2>Suffixes</h2>
{$suffixes}</section>

<section class=keep><h2>Borrowed words</h2>
<p>International words skip the sound rules, because they entered both languages late. They only get Latvian spelling and a Latvian ending. The program recognises them by letters such as <i>f, h</i> and <i>ch</i>, by endings such as <i>-cija</i>, and from a list.</p>
{$borrowed}</section>

<section class=keep><h2>False friends</h2>
<p>No sound rule can fix these. They look familiar and mean something else, so learn them first.</p>
<div class=two>{friends(@friends[0..8])}{friends(@friends[9..17])}</div></section>

<section class=keep><h2>Known gaps</h2>
<ul class=steps>
<li><b>{lt('sr')} <span class=ar>→</span> {lv('str')}</b> is a regular change that the program does not apply: {example('srovė/strāva')}.</li>
<li><b>{lt('pj, bj')} <span class=ar>→</span> {lv('pļ, bļ')}</b> is also missing: {example('pjauti/pļaut')}. It cannot apply everywhere, because endings keep <i>pj</i>, as in rule 21.</li>
<li><b>Some Latvian words keep the <i>n</i></b> that rules 9–12 remove. They are usually explained as loans from Curonian, for example {lv('dzintars')} “amber”, Lithuanian {lt('gintaras')}.</li>
<li><b>The Latvian words in brackets</b> and the “Looks like” column were written from memory, not checked in a dictionary.</li>
</ul></section>

<section class=keep><h2>Sources</h2>
<ul class="steps src">
<li>J. Endzelīns, comparative grammar of the Baltic languages, introduction in English translation: rules 1–6, 9–14, 19–20, the masculine singular endings {lv('-am')} and {lv('-ā')}, the past in {lv('-oja')}, and the shortened endings. <a href="https://valoda.ailab.lv/latval/vispareji/intro3.htm">valoda.ailab.lv/latval/vispareji/intro3.htm</a></li>
<li>Wiktionary, entries for the prefixes and suffixes marked “Related”, and for {lv('-šana')}, {lv('pļaut')}, {lt('srovė')} and {lv('dzintars')}. <a href="https://en.wiktionary.org">en.wiktionary.org</a></li>
<li>Wikipedia, “Lithuanian phonology” (rule 7) and “Latvian declension” (the instrumental). <a href="https://en.wikipedia.org/wiki/Latvian_declension">en.wikipedia.org/wiki/Latvian_declension</a></li>
<li>D. Kiseliūnaitė, on adjective degrees in Lithuanian and Latvian dialects (2024, abstract only): the two languages’ comparatives and superlatives have no common origin. <a href="https://www.degruyterbrill.com/document/doi/10.1515/dialect-2024-0004/html">doi.org/10.1515/dialect-2024-0004</a></li>
<li>“On binding, lexical and superlexical prefixes, and SI in the Baltic verb”, <i>Canadian Journal of Linguistics</i> (abstract only): the reflexive in rule 29. <a href="https://cambridge.org/core/journals/canadian-journal-of-linguistics-revue-canadienne-de-linguistique/article/on-binding-lexical-and-superlexical-prefixes-and-si-in-the-baltic-verb/48857AC712F7E48C22542432CE84F145">cambridge.org</a></li>
<li>R. Derksen, on Latvian words from Curonian, <i>Baltistica</i> 59. <a href="https://www.journals.vu.lt/baltistica/article/view/Baltistica.59.1.2543">journals.vu.lt/baltistica/article/view/Baltistica.59.1.2543</a></li>
</ul>
<p class=note>“Spelling” is a judgement about how the letters are pronounced today, not taken from a source. So are the <i class=ne>≠</i> marks not covered above: there, the sound rules would give a different ending.</p></section>
</html>
HTML
