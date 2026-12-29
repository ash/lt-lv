# lt-lv

Turns Lithuanian text into pseudo-Latvian, so that someone who knows Latvian
can get the gist. It is not a translator: grammar is copied word for word.

    $ bin/lt2lv "Mano brolis gyvena prie ežero."
    Mans brālis dzīvo pie ezera.

    $ bin/lt2lv -i -f=samples/tale.txt     # original above, result below
    $ bin/lt2lv -e "Žmonės maudosi"        # how each word was converted
    $ pbpaste | bin/lt2lv                  # reads standard input

## How it works

1. **Dictionary** (`data/`). Unrelated words and false friends. Nouns,
   adjectives and verbs are listed once; the program inflects both sides and
   pairs the forms, so `žmogus cilvēks` also covers *žmogaus → cilvēka*.
2. **Sound rules** (`lib/Lingua/LtLv.rakumod`) for all other words:
   *ranka → roka*, *maudytis → maudīties*.
3. **Neighbours**: *turi dirbti → vajag strādāt*, *su Estija → ar Igauniju*.

| File | Line format |
|---|---|
| `words.txt` | `labai = ļoti`; exact forms and phrases |
| `nouns.txt` | `knyga grāmata`; `:f` for *-is/-s* feminines, `:p` plural only, `:n` like *ūdens* |
| `adjectives.txt` | `geras labs` |
| `verbs.txt` | infinitive, 3rd present, 3rd past; then infinitive, 1st present, 3rd present, 1st past |
| `borrowed.txt` | beginnings of international words, which the sound rules would mangle |

If a word comes out wrong, add a line to one of these files. `-e` shows which
words were only guessed ("rules").

All the rules, with examples, are in [docs/rules.pdf](docs/rules.pdf). After changing
the code, rebuild it with `docs/make-pdf` (needs Google Chrome).

## Known limits

- Ambiguous forms get one reading: *sūnus* is always *dēls*, though it can be
  *dēlus*; *namo* is always *mājup*, never "of the house".
- Adjectives keep the Lithuanian gender: *didžiausias miestas* gives
  *vislielākais pilsēta*.
- *mano, tavo, savo* are always *mans, tavs, savs*.
- Unlisted words with no Latvian relative come out as invented words.

## Tests

    for t in t/*.rakutest; do raku $t; done

## License

[Artistic License 2.0](LICENSE)
