unit module Lingua::LtLv;

# Lithuanian -> pseudo-Latvian, in two layers:
#   1. a dictionary (data/*.txt) for false friends and unrelated words;
#      nouns, adjectives and verbs are listed once and inflected here;
#   2. regular sound correspondences for everything else.

# --------------------------------------------------------------- sound rules

# 'J' is an internal marker for the softening "i" of Lithuanian (broliai =
# brolJai). It melts into the preceding consonant.
sub soften($s is copy) {
    $s ~~ s:g/dzJ/dz/;
    $s ~~ s:g/(<[pbmv]>)J/$0j/;
    $s ~~ s:g/lJ/ļ/;
    $s ~~ s:g/nJ/ņ/;
    $s ~~ s:g/<[st]>J/š/;
    $s ~~ s:g/<[zd]>J/ž/;
    $s ~~ s:g/J//;
    $s
}

my @borrowed;    # stem pairs from data/borrowed.txt, longest first

sub looks-borrowed(Str $w) {
    so $w ~~ / <[fhxqw]> | <[cszngrd]> ij | olog | izm | energ
             | <!after ^n> etik | itik | istik | matik /
}

sub stem-borrowed($s is copy) {
    $s ~~ s:g/ch/h/;
    $s ~~ s:g/uo/o/;
    $s ~~ s:g/acij/ācij/;
    $s ~~ s:g/g <?before <[eėiy]>>/ģ/;
    $s ~~ s:g/k <?before <[eėiy]>>/ķ/;
    $s ~~ s:g/y/ī/;
    $s ~~ s:g/ė/ē/;
    $s ~~ s:g/J//;
    $s
}

# The order matters: each rule sees the output of the ones above it.
sub stem-native($s is copy) {
    # prefixes
    $s ~~ s/^ iš /iz/;
    $s ~~ s/^ už /aiz/;
    $s ~~ s/^ į /ie/;
    $s ~~ s/^ są /sa/;
    $s ~~ s/^ pri <?before <-[aeiouyėąęįųū]>>/pie/;
    $s ~~ s/^ per <?before . . >/pār/;
    $s ~~ s/^ nu <?before <-[aeiouyėąęįųū]> . >/nuo/;   # nuo -> no below
    $s ~~ s/^ su <?before <-[aeiouyėąęįųū]> . . >/sa/;
    # suffix: darbininkas -> darbinieks
    $s ~~ s/ink $/iek/;

    $s ~~ s:g/i <?before <[aąouųū]>>/J/;
    # k, g before front vowels
    $s ~~ s:g/k <?before <[eęėiyįJ]>>/c/;
    $s ~~ s:g/g <?before <[eęėiyįJ]>>/dz/;
    # sibilants; "ž" first so that "dž -> ž" does not feed it
    $s ~~ s:g/š/s/;
    $s ~~ s:g/<!after d> ž/z/;
    $s ~~ s:g/dž/ž/;
    $s ~~ s:g/č/š/;
    # o -> ā before new o's appear from uo, an, ą
    $s ~~ s:g/<!after u> o/ā/;
    $s ~~ s:g/uo/o/;
    # vowel + nasal before a consonant
    $s ~~ s:g/an <?before <[bcdgkpstzšž]>>/o/;
    $s ~~ s:g/en <?before <[bcdgkpstzšž]>>/ie/;
    $s ~~ s:g/in <?before <[bcdgkpstzšž]>>/ī/;
    $s ~~ s:g/un <?before <[bcdgkpstzšž]>>/ū/;
    $s ~~ s:g/am <?before <[bp]>>/o/;
    $s ~~ s:g/em <?before <[bp]>>/ie/;
    $s ~~ s:g/ą/o/;
    $s ~~ s:g/ę/ie/;
    $s ~~ s:g/į/ī/;
    $s ~~ s:g/ų/ū/;
    $s ~~ s:g/y/ī/;
    $s ~~ s:g/ė/ē/;
    $s
}

# Lithuanian ending -> Latvian ending. The longest match wins.
my %ending =
    # nouns and adjectives
    'as' => 's',      'o' => 'a',       'ui' => 'am',     'ą' => 'u',
    'u' => 'u',       'e' => 'ā',       'ai' => 'i',      'ų' => 'u',
    'ams' => 'iem',   'us' => 'us',     'ais' => 'iem',   'uose' => 'os',
    'is' => 'is',     'ys' => 'is',     'į' => 'i',       'yje' => 'ī',
    'ias' => 'Jš',    'io' => 'Ja',     'iui' => 'im',    'ią' => 'Ju',
    'iu' => 'Ju',     'iai' => 'Ji',    'ių' => 'Ju',     'iams' => 'Jiem',
    'ius' => 'Jus',   'iais' => 'Jiem', 'iuose' => 'Jos', 'iaus' => 'Ja',
    'iuje' => 'Jā',   'aus' => 'us',    'uje' => 'ū',     'umi' => 'u',
    'a' => 'a',       'os' => 'as',     'oje' => 'ā',     'oms' => 'ām',
    'omis' => 'ām',   'ose' => 'ās',    'ia' => 'Ja',     'ios' => 'Jas',
    'ioje' => 'Jā',   'ioms' => 'Jām',  'iomis' => 'Jām', 'iose' => 'Jās',
    'ė' => 'e',       'ės' => 'es',     'ei' => 'ei',     'ę' => 'i',
    'ėje' => 'ē',     'ėms' => 'ēm',    'ėmis' => 'ēm',   'ėse' => 'ēs',
    'es' => 'es',     'ies' => 's',     'ims' => 'īm',    'imis' => 'īm',
    'imi' => 'i',     'yse' => 'īs',    'am' => 'am',     'iam' => 'am',
    'iame' => 'ā',    'i' => 'i',       'iems' => 'iem',
    # definite adjectives
    'asis' => 'ais',  'ysis' => 'ais',  'oji' => 'ā',     'ieji' => 'ie',
    'ųjų' => 'o',     'iųjų' => 'o',    'ąją' => 'o',     'iąją' => 'o',
    'ąjį' => 'o',     'įjį' => 'o',     'osios' => 'ās',  'iosios' => 'ās',
    'ajam' => 'ajam', 'ajame' => 'ajā', 'uosius' => 'os', 'iesiems' => 'ajiem',
    'ojoje' => 'ajā', 'iojoje' => 'ajā',
    'ioji' => 'ā',    'iajam' => 'ajam', 'iajame' => 'ajā', 'iuosius' => 'os',
    # comparison
    'esnis' => 'āks', 'esnė' => 'āka',  'esni' => 'āki',  'esnio' => 'āka',
    'esnės' => 'ākas', 'esnių' => 'āku', 'esnius' => 'ākus', 'esnę' => 'āku',
    'esnį' => 'āku',  'iausias' => 'ākais', 'iausia' => 'ākā',
    'iausi' => 'ākie', 'iausių' => 'āko', 'iausią' => 'āko', 'iausio' => 'ākā',
    'iausios' => 'ākās', 'iausiai' => 'āk',
    # adverbs and abstract nouns
    'iškai' => 'iski', 'ybė' => 'ība',  'ybės' => 'ības', 'ybę' => 'ību',
    'ybei' => 'ībai', 'ybių' => 'ību',  'ybėje' => 'ībā', 'ybėms' => 'ībām',
    'ymas' => 'īšana', 'ymo' => 'īšanas', 'ymą' => 'īšanu', 'ymui' => 'īšanai',
    'ymu' => 'īšanu', 'yme' => 'īšanā', 'avimas' => 'ošana',
    'avimo' => 'ošanas', 'avimą' => 'ošanu', 'avimui' => 'ošanai',
    'iavimas' => 'Jošana', 'iavimo' => 'Jošanas', 'iavimą' => 'Jošanu',
    'imas' => 'šana', 'imo' => 'šanas', 'imą' => 'šanu',  'imui' => 'šanai',
    'imu' => 'šanu',  'inimas' => 'ināšana', 'inimo' => 'ināšanas',
    'inimą' => 'ināšanu', 'inimu' => 'ināšanu', 'ėjimas' => 'ēšana',
    'ėjimo' => 'ēšanas', 'ėjimą' => 'ēšanu',
    'ytoja' => 'ītāja', 'ėtoja' => 'ētāja',
    # verbs
    'oja' => 'o',     'ojasi' => 'ojas',
    'ti' => 't',      'ame' => 'am',    'ate' => 'at',    'ome' => 'ām',
    'ote' => 'āt',    'ime' => 'ām',    'ite' => 'āt',    'ėme' => 'ām',
    'ėte' => 'āt',    'au' => 'u',      'iau' => 'Ju',    'avo' => 'oja',
    'iauti' => 'Jot', 'iavo' => 'Joja', 'iauja' => 'Jo',
    'auti' => 'ot',   'auja' => 'o',    'uoja' => 'o',    'inti' => 'ināt',
    'ino' => 'ināja', 'siu' => 'šu',    'si' => 'si',     'sime' => 'sim',
    'site' => 'siet', 'čiau' => 'tu',   'tum' => 'tu',    'tų' => 'tu',
    'tume' => 'tu',   'tumėte' => 'tu', 'k' => '',        'kite' => 'iet',
    'kime' => 'sim',  'ant' => 'ot',    'iant' => 'Jot',  'ęs' => 'is',
    'antis' => 'ošs', 'anti' => 'oša',  'antys' => 'oši', 'ančio' => 'oša',
    'ančių' => 'ošu', 'ančios' => 'ošas', 'ančią' => 'ošu',
    # reflexive verbs
    'ytis' => 'īties', 'ėtis' => 'ēties', 'otis' => 'āties',
    'intis' => 'ināties', 'osi' => 'ās', 'ėsi' => 'ēs',   'asi' => 'as',
    'iasi' => 'Jas';

sub split-ending(Str $w, Int $min-stem = 1) {
    for reverse 1 .. ($w.chars - $min-stem min 7) -> $n {
        my $e = $w.substr(*-$n);
        next unless %ending{$e}:exists;
        my $stem = $w.substr(0, $w.chars - $n);
        # never cut a diphthong in two: kaimas is kaim-as, not ka-imas
        next if $stem ~~ /<[aeiouyėąęįųū]> $/ && $e ~~ /^ <[aeiouyėąęįųū]>/;
        next unless $stem ~~ /<[aeiouyėąęįųū]>/ || $stem.chars > 2;
        return $stem, $e, %ending{$e};
    }
    $w, '', ''
}

#| Convert one lower-case word by sound rules alone
sub by-rules(Str $w --> Str) is export {
    load-dictionary;
    # Lithuanian puts the reflexive -si- after the prefix, Latvian puts it at
    # the end: ap-si-rengti -> ap-...-ties
    if $w ~~ /^ (iš|už|nu|pri|per|į|su|pa|ap|at) si (<-[aeiouyėąęįųū]> . . .+) $/ {
        my $plain = by-rules("$0$1");
        return $1 ~~ /<[iy]>m [as|o|ui|ą|u|e|ai|ų|ams|us|ais|uose] $/
            ?? $plain !! lv-reflexive($plain);
    }
    # borrowed stems never soften, hence no J
    with @borrowed.first({ $w.starts-with(.key) }) {
        my ($stem, $, $lv) = split-ending($w, .key.chars);
        return .value ~ stem-borrowed($stem.substr(.key.chars)) ~ $lv.subst('J', '');
    }
    my ($stem, $lt, $lv) = split-ending($w);
    return stem-borrowed($stem) ~ $lv.subst('J', '') if looks-borrowed($w);
    # a front vowel in the ending still softens the stem's k/g (penki -> pieci),
    # but not in the locative (lauke -> laukā) or before -šana (-imas)
    my $front = $lt ne 'e' && !$lv.starts-with('š') && $lt ~~ /^ <[eęėiyį]>/;
    my $s = stem-native($stem ~ ($front ?? 'i' !! ''));
    $s .= chop if $front;
    soften($s ~ $lv)
}

# --------------------------------------------------------------- paradigms

# Cases: nom gen dat acc ins loc, singular then plural.
my %lt-noun =
    as  => <as o ui ą u e ai ų ams us ais uose>,
    ias => <ias io iui ią iu yje iai ių iams ius iais iuose>,
    is  => <is io iui į iu yje iai ių iams ius iais iuose>,
    ys  => <ys io iui į iu yje iai ių iams ius iais iuose>,
    us  => <us aus ui ų umi uje ūs ų ums us umis uose>,
    ius => <ius iaus iui ių iumi iuje iai ių iams ius iais iuose>,
    a   => <a os ai ą a oje os ų oms as omis ose>,
    ia  => <ia ios iai ią ia ioje ios ių ioms ias iomis iose>,
    ė   => <ė ės ei ę e ėje ės ių ėms es ėmis ėse>,
    isf => <is ies iai į imi yje ys ių ims is imis yse>,
    uo  => <uo ens eniui enį eniu enyje enys enų enims enis enimis enyse>;

my %lv-noun =
    s   => <s a am u u ā i u iem us iem os>,
    š   => <š a am u u ā i u iem us iem os>,
    is  => <is Ja im i i ī Ji Ju Jiem Jus Jiem Jos>,
    us  => <us us um u u ū i u iem us iem os>,
    a   => <a as ai u u ā as u ām as ām ās>,
    e   => <e es ei i i ē es Ju ēm es ēm ēs>,
    sf  => <s s ij i i ī is Ju īm is īm īs>,
    sn  => <s s im i i ī Ji Ju Jiem Jus Jiem Jos>;

# plural-only lemmas (marked :p) -> the class they decline by
my %lt-plural = iai => 'is', ai => 'as', os => 'a', ės => 'ė', ys => 'isf';
my %lv-plural = i => 's', as => 'a', es => 'e', is => 'sf';

my @lt-adj-m-as = <as o am ą u ame i ų iems us ais uose>;
my @lt-adj-f-as = <a os ai ą a oje os ų oms as omis ose>;
my @lt-adj-m-us = <us aus iam ų iu iame ūs ių iems ius iais iuose>;
my @lt-adj-f-us = <i ios iai ią ia ioje ios ių ioms ias iomis iose>;
my @lt-adj-m-is = <is io iam į iu iame i ių iems ius iais iuose>;
my @lt-adj-f-is = <ė ės ei ę e ėje ės ių ėms es ėmis ėse>;
my @lt-def-m = <asis ojo ajam ąjį uoju ajame ieji ųjų iesiems uosius aisiais uosiuose>;
my @lt-def-f = <oji osios ajai ąją ąja ojoje osios ųjų osioms ąsias osiomis osiose>;
my @lv-adj-m = <s a am u u ā i u iem us iem os>;
my @lv-adj-f = <a as ai u u ā as u ām as ām ās>;
my @lv-def-m = <ais ā ajam o o ajā ie o ajiem os ajiem ajos>;
my @lv-def-f = <ā ās ajai o o ajā ās o ajām ās ajām ajās>;

# Lithuanian t, d become č, dž before i + back vowel; j absorbs that i
sub lt-join(Str $stem, Str $end) {
    if $end ~~ /^ i <[aąouųū]>/ {
        return $stem ~ $end.substr(1)    if $stem.ends-with('j');
        return $stem.chop ~ 'č'  ~ $end if $stem.ends-with('t');
        return $stem.chop ~ 'dž' ~ $end if $stem.ends-with('d');
    }
    $stem ~ $end
}

sub lemma-class(Str $entry, %table, %plural) {
    my ($word, $mark) = $entry.split(':');
    $mark //= '';
    my @known = $mark eq 'p' ?? %plural.keys !! %table.keys.grep(*.chars < 4);
    my $end = @known.sort(-*.chars).first({ $word.ends-with($_) })
        // die "No declension for '$entry'";
    my $stem  = $word.substr(0, $word.chars - $end.chars);
    my $class = $mark eq 'p' ?? %plural{$end}
             !! $mark        ?? $end ~ $mark
             !!                 $end;
    $stem, $class, $mark eq 'p'
}

sub noun-forms(Str $lt, Str $lv) is export {
    my ($ls, $lc, $lp) = lemma-class($lt, %lt-noun, %lt-plural);
    my ($vs, $vc, $vp) = lemma-class($lv, %lv-noun, %lv-plural);
    my @l = %lt-noun{$lc}.map({ lt-join($ls, $_) });
    my @v = %lv-noun{$vc}.map({ soften($vs ~ $_) });
    @v = %lv-noun<is>.map({ .starts-with('J') ?? $vs.chop ~ 'č' ~ .substr(1) !! $vs ~ $_ })
        if $vc eq 'is' && $vs.ends-with('c');
    # a plural-only noun may match a singular one: pinigai -> nauda
    @l = @l[6..11] if $lp;
    @v = $vp ?? @v[6..11] !! @v[0..5] if $lp || $vp;
    gather for ^@l.elems -> $i { take @l[$i] => @v[$i % @v.elems] }
}

sub adjective-forms(Str $lt, Str $lv) is export {
    my $vs = $lv.chop;
    my $class = $lt.substr(*-2);
    my $ls = $lt.substr(0, $lt.chars - 2);
    my ($m, $f) = do given $class {
        when 'us' { @lt-adj-m-us, @lt-adj-f-us }
        when 'is' { @lt-adj-m-is, @lt-adj-f-is }
        default   { @lt-adj-m-as, @lt-adj-f-as }
    }
    gather {
        # adverbs first: -ai is far more often an adverb than a dative
        take lt-join($ls, $class eq 'as' ?? 'ai' !! 'iai') => $vs ~ 'i';
        take lt-join($ls, 'iau')    => $vs ~ 'āk';
        take lt-join($ls, 'iausiai') => 'vis' ~ $vs ~ 'āk';
        for ^12 -> $i {
            take lt-join($ls, $m[$i]) => $vs ~ @lv-adj-m[$i];
            take lt-join($ls, $f[$i]) => $vs ~ @lv-adj-f[$i];
        }
        take $ls ~ 'u' => $vs ~ 'i' if $class eq 'us';
        for ^12 -> $i {
            my ($dm, $df) = @lt-def-m[$i], @lt-def-f[$i];
            if $class ne 'as' {
                $dm = $i == 0 ?? 'ysis' !! $i == 3 ?? 'įjį' !! $dm ~~ /^i/ ?? $dm !! 'i' ~ $dm;
                $df = 'i' ~ $df;
            }
            take lt-join($ls, $dm) => $vs ~ @lv-def-m[$i];
            take lt-join($ls, $df) => $vs ~ @lv-def-f[$i];
            # comparative and superlative
            take $ls ~ 'esn' ~ @lt-adj-m-is[$i] => $vs ~ 'āk' ~ @lv-adj-m[$i];
            take $ls ~ 'esn' ~ @lt-adj-f-is[$i] => $vs ~ 'āk' ~ @lv-adj-f[$i];
            take lt-join($ls, 'iaus' ~ ($i == 0 ?? 'ias' !! $i == 6 ?? 'i' !! @lt-adj-m-is[$i] ~~ /^i/
                    ?? @lt-adj-m-is[$i] !! 'ią')) => 'vis' ~ $vs ~ 'āk' ~ @lv-def-m[$i];
            take lt-join($ls, 'iaus' ~ (|%lt-noun<ia>)[$i]) => 'vis' ~ $vs ~ 'āk' ~ @lv-def-f[$i];
        }
    }
}

sub lt-reflexive(Str $w) {
    given $w {
        when /'ti' $/       { $w ~ 's' }
        when /u $/          { $w.chop ~ 'uosi' }
        when /<[aeoų]> $/ && !/<[mt]> e $/ { $w ~ 'si' }
        when /ė $/          { $w ~ 'si' }
        when /<[mt]> e $/   { $w.chop ~ 'ės' }
        when /<[ae]> i $/   { $w ~ 'si' }
        when /i $/          { $w.chop ~ 'iesi' }
        when /<[sk]> $/     { $w ~ 'is' }
        when /u $/          { $w ~ 'si' }
        default             { $w ~ 'is' }
    }
}

sub lv-reflexive(Str $w) {
    given $w {
        when /<[āoē]> $/ { $w ~ 'jas' }
        when /u $/  { $w.chop ~ 'os' }
        when /a $/  { $w.chop ~ 'ās' }
        when /e $/  { $w.chop ~ 'ēs' }
        when /i $/  { $w ~ 'es' }
        when /is $/ { $w.chop ~ 'es' }
        when /<[tms]> $/ { $w ~ 'ies' }
        default     { $w ~ 'as' }
    }
}

# lt: infinitive, 3rd present, 3rd past
# lv: infinitive, 1st present, 3rd present, 1st past
sub verb-forms(*@f) is export {
    my ($li, $lp, $lq, $vi, $vp, $v3, $vq) = @f;
    # either side can be reflexive without the other: bijoti -> baidīties
    my $lt-refl = $li.ends-with('tis');
    my $lv-refl = $vi.ends-with('ties');
    if $lt-refl {
        $li .= chop;
        $_ = .substr(0, .chars - 2) for $lp, $lq;
    }
    if $lv-refl {
        $vi = $vi.substr(0, $vi.chars - 3);
        $_ = .substr(0, .chars - 2) ~ 'u' for $vp, $vq;
        $v3 = $v3.ends-with('jas') ?? $v3.substr(0, $v3.chars - 3)
           !! $v3.ends-with('ās')  ?? $v3.substr(0, $v3.chars - 2) ~ 'a'
           !!                         $v3.substr(0, $v3.chars - 2);
    }
    my $l  = $li.substr(0, $li.chars - 2);
    my $v  = $vi.chop;
    my $p  = $vp.chop;
    my $q  = $vq.chop;
    my $v2 = $vp.ends-with('ju') && $v3 eq $vp.substr(0, $vp.chars - 2) ?? $v3 !! $p ~ 'i';
    my $th = $v3.ends-with('a') ?? 'ā' !! 'a';

    my @finite = gather {
        take $li => $vi;
        # present
        my $lps = $lp.chop;
        my @pres = $lp.ends-with('o')  ?? <au ai o ome ote>
                !! $lp.ends-with('i')  ?? <iu i i ime ite>
                !! $lp.ends-with('ia') ?? <iu i ia iame iate>
                !!                        <u i a ame ate>;
        $lps = $lp.substr(0, $lp.chars - 2).subst(/dž $/, 'd').subst(/č $/, 't') if $lp.ends-with('ia');
        # 3rd person first: it is commoner in prose than "tu" when both coincide
        take $lp => $v3;
        for @pres Z ($vp, $v2, $v3, $p ~ $th ~ 'm', $p ~ $th ~ 't') -> ($e, $lv) {
            take lt-join($lps, $e) => $lv;
        }
        # past
        my @past = $lq.ends-with('o') ?? <au ai o ome ote> !! <iau ei ė ėme ėte>;
        for @past Z <u i a ām āt> -> ($e, $lv) {
            take lt-join($lq.chop, $e) => $q ~ $lv;
        }
        # future
        my ($fs, $s) = $l ~~ /<[šž]> $/ ?? ($l.chop, 'š')
                    !! $l ~~ /<[sz]> $/ ?? ($l.chop, 's') !! ($l, 's');
        my $vf = $v ~~ /<[sz]> $/ ?? $q ~ 'ī' !! $v;
        take $fs ~ $s ~ .key => $vf ~ .value
            for 'iu' => 'šu', 'i' => 'si', '' => 's', 'ime' => 'sim', 'ite' => 'siet';
        # conditional, imperative, habitual past
        take $l ~ $_ => $vi ~ 'u' for <čiau tum tų tume tumėme tumėte tumėt>;
        my $ls = $l ~~ /<[kg]> $/ ?? $l.chop !! $l;
        take $ls ~ 'k'    => $v2;
        take $ls ~ 'kite' => $p ~ 'iet';
        take $ls ~ 'kime' => $vf ~ 'sim';
        take $l ~ 'davau'  => "mēdzu $vi";
        take $l ~ 'davai'  => "mēdzi $vi";
        take $l ~ 'davo'   => "mēdza $vi";
        take $l ~ 'davome' => "mēdzām $vi";
        take $l ~ 'davote' => "mēdzāt $vi";
    }
    if $lt-refl || $lv-refl {
        return @finite.map({
            my @lv = .value.words;
            @lv[*-1] = lv-reflexive(@lv[*-1]) if $lv-refl;
            ($lt-refl ?? lt-reflexive(.key) !! .key) => @lv.join(' ')
        }).List;
    }

    my @participles = gather {
        for ^12 -> $i {
            take $l ~ 't' ~ @lt-adj-m-as[$i] => $v ~ 't' ~ @lv-adj-m[$i];
            take $l ~ 't' ~ @lt-adj-f-as[$i] => $v ~ 't' ~ @lv-adj-f[$i];
            my $pp = $lp ~ 'm';
            take $pp ~ @lt-adj-m-as[$i] => $p ~ $th ~ 'm' ~ @lv-adj-m[$i];
            take $pp ~ @lt-adj-f-as[$i] => $p ~ $th ~ 'm' ~ @lv-adj-f[$i];
        }
        my $ap = $lp.ends-with('i') ?? $lp !! $lp.ends-with('o') ?? $lp.chop ~ 'a' !! $lp;
        take $ap ~ 'nt' => $p ~ 'ot';
        take $ap ~ .key => $p ~ 'oš' ~ .value
            for 'ntis' => 's', 'nti' => 'a', 'ntys' => 'i', 'nčio' => 'a', 'nčios' => 'as',
                'nčių' => 'u', 'nčią' => 'u', 'ntį' => 'u', 'nčius' => 'us', 'ntiems' => 'iem';
        my $u = $lq.ends-with('ė') ?? 'iu' !! 'u';
        take $lq.chop ~ 'ęs' => $q ~ 'is';
        take $lq.chop ~ 'ę'  => $q ~ 'uši';
        take lt-join($lq.chop, $u ~ .key) => $q ~ .value
            for 'si' => 'usi', 'sio' => 'uša', 'sios' => 'ušas', 'sių' => 'ušu',
                'sią' => 'ušu', 'sius' => 'ušus', 'siems' => 'ušiem';
        take $l ~ 'dam' ~ .key => $v ~ 'dam' ~ .value
            for 'as' => 's', 'a' => 'a', 'i' => 'i', 'os' => 'as';
    }
    |@finite, |@participles
}

# --------------------------------------------------------------- dictionary

my %words;    # listed as they are; may contain phrases
my %forms;    # generated from nouns and adjectives
my %verbs;    # generated from verbs; these also take prefixes
my $longest-phrase = 1;

sub data-lines(Str $name) {
    $?FILE.IO.parent(3).add("data/$name.txt").lines
        .map(*.subst(/\s* '#' .*/, '').trim).grep(*.chars)
}

sub load-dictionary {
    return if %words;
    for data-lines('words') {
        my ($lt, $lv) = .split(/\s* '=' \s*/);
        %words{$lt} = $lv;
        $longest-phrase max= $lt.words.elems;
    }
    @borrowed = data-lines('borrowed').map({
        my ($lt, $lv) = .split(/\s* '=' \s*/);
        $lt => $lv // stem-borrowed($lt)
    }).sort(-*.key.chars);
    # the first reading of an ambiguous form wins
    for data-lines('nouns')      { %forms{.key} //= .value for noun-forms(|.words) }
    for data-lines('adjectives') { %forms{.key} //= .value for adjective-forms(|.words) }
    for data-lines('verbs')      { %verbs{.key} //= .value for verb-forms(|.words) }
}

sub dictionary-size is export {
    load-dictionary;
    %words.elems + %forms.elems + %verbs.elems
}

my @prefix =
    'iš' => 'iz', 'už' => 'aiz', 'nu' => 'no', 'pri' => 'pie', 'per' => 'pār',
    'į' => 'ie', 'su' => 'sa', 'pa' => 'pa', 'ap' => 'ap', 'at' => 'at',
    'api' => 'ap', 'ati' => 'at', 'pra' => 'pa';

sub in-dictionary(Str $w) {
    return $_ with %words{$w} // %verbs{$w} // %forms{$w};
    if $w.starts-with('nebe') {
        return "vairs ne$_" with %verbs{$w.substr(4)};
    }
    if $w.starts-with('ne') && $w.chars > 4 {
        my $rest = $w.substr(2);
        return "ne$_" with %verbs{$rest} // %forms{$rest} // prefixed($rest);
        if $rest.starts-with('si') {
            return 'ne' ~ lv-reflexive($_) with %verbs{$rest.substr(2)};
        }
    }
    prefixed($w)
}

sub prefixed(Str $w) {
    for @prefix -> $p {
        next unless $w.starts-with($p.key);
        my $rest = $w.substr($p.key.chars);
        next if $rest.chars < 3;
        return $p.value ~ $_ with %verbs{$rest};
        if $rest.starts-with('si') {
            return $p.value ~ lv-reflexive($_) with %verbs{$rest.substr(2)};
        }
    }
    Str
}

# --------------------------------------------------------------- text

my %case-ending = %lt-noun.values.map(*.Slip).map({ $_ => True });

# Names keep their stem and only change the case ending: Eglę -> Egli
sub split-name(Str $w) {
    my ($stem, $lt, $lv) = split-ending($w);
    %case-ending{$lt} ?? ($stem, $lv) !! ($w, '')
}

sub match-case(Str $from, Str $to) {
    $from.chars > 1 && $from eq $from.uc ?? $to.uc
        !! $from.substr(0, 1) ne $from.substr(0, 1).lc ?? $to.tc !! $to
}

# Things that are not Lithuanian words: abbreviations, numerals, other scripts
sub leave-alone(Str $w, Str $before, Bool $all-caps) {
    $w.chars == 1
        || !$all-caps && $w eq $w.uc
        || $before ~~ /\d '-' $/
        || $w ~~ /<-[a..zA..ZąčęėįšųūžĄČĘĖĮŠŲŪŽ]>/
}

# Adjustments that depend on the neighbouring words. @t is the output of
# analyse, so words sit next to gaps; only a plain space counts as adjacent.
my %must = turi => 'vajag', turėjo => 'vajadzēja', turės => 'vajadzēs';

sub adjust(@t) {
    my $after-su = False;
    for @t.kv -> $i, %w {
        if %w<how> eq 'gap' {
            $after-su = False if %w<lt> ne ' ';
            next;
        }
        my $lt = %w<lt>.lc;
        # turi dirbti: "must work", not "holds work"
        if %must{$lt} && $i + 2 < @t && @t[$i + 1]<lt> eq ' ' && @t[$i + 2]<lt> ~~ /ti s? $/ {
            %w<lv> = match-case(%w<lt>, %must{$lt});
        }
        # su Estija: the Latvian "ar" wants -u, -i
        if $after-su && $lt ~~ /<[ae]> $/ {
            %w<lv> = %w<lv>.subst(/a $/, 'u').subst(/e $/, 'i');
        }
        else {
            $after-su = $lt eq 'su';
        }
    }
}

sub capitalised(Str $w) { $w.substr(0, 1) ne $w.substr(0, 1).lc }

#| Convert a text; returns a list of { lt, lv, how } where how is one of
#| dictionary, rules, name (stem kept; also
#| abbreviations) or gap (spaces, punctuation, digits)
sub analyse(Str $text) is export {
    load-dictionary;
    my $all-caps = $text eq $text.uc;
    my @t = $text.comb(/ <:L>+ | <-:L>+ /);

    # A capital in mid-sentence means a name, wherever else that word occurs
    my %name;
    for @t.kv -> $i, $w {
        next unless $i > 1 && $w ~~ /^<:L>/ && capitalised($w);
        %name{split-name($w)[0]} = True if @t[$i - 1] ~~ /^ <[\ ,]>+ $/;
    }

    my @out;
    my $i = 0;
    TOKEN: while $i < @t {
        my $w = @t[$i];
        if $w !~~ /^<:L>/ {
            @out.push: %( lt => $w, lv => $w, how => 'gap' );
            $i++;
            next;
        }
        for reverse 2 .. $longest-phrase -> $n {
            my $last = $i + 2 * ($n - 1);
            next if $last >= @t;
            my $phrase = @t[$i .. $last].join;
            with %words{$phrase.lc} {
                @out.push: %( lt => $phrase, lv => (capitalised($w) ?? .tc !! $_), how => 'dictionary' );
                $i = $last + 1;
                next TOKEN;
            }
        }
        my $lc = $w.lc;
        with in-dictionary($lc) {
            @out.push: %( lt => $w, lv => match-case($w, $_), how => 'dictionary' );
        }
        elsif leave-alone($w, $i ?? @t[$i - 1] !! '', $all-caps) {
            @out.push: %( lt => $w, lv => $w, how => 'name' );
        }
        elsif capitalised($w) && %name{split-name($w)[0]} {
            @out.push: %( lt => $w, lv => soften(split-name($w).join), how => 'name' );
        }
        else {
            @out.push: %( lt => $w, lv => match-case($w, by-rules($lc)), how => 'rules' );
        }
        $i++;
    }
    adjust(@out);
    @out
}

sub lt-to-lv(Str $text --> Str) is export {
    analyse($text).map(*<lv>).join
}
