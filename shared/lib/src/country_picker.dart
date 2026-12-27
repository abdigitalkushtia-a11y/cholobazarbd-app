import 'package:flutter/material.dart';

import 'countries.dart';
import 'strings.dart';
import 'ui.dart';

/// নিচ থেকে ওঠা দেশের তালিকা, খোঁজার ঘরসহ। না বাছলে null।
Future<Country?> pickCountry(BuildContext context, Country current) => showModalBottomSheet<Country>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  backgroundColor: kCard,
  shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
  builder: (_) => _CountryList(current),
);

class _CountryList extends StatefulWidget {
  const _CountryList(this.current);
  final Country current;

  @override
  State<_CountryList> createState() => _CountryListState();
}

class _CountryListState extends State<_CountryList> {
  List<Country> list = findCountries('');

  @override
  Widget build(BuildContext context) {
    final ink = kInk;
    final muted = kMuted;
    final media = MediaQuery.of(context);
    return Padding(
      // কিবোর্ড উঠলে তালিকা যেন ঢাকা না পড়ে
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: SizedBox(
        height: media.size.height * 0.75,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
              child: Text(S.chooseCountry, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: ink)),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                key: const Key('countrySearch'),
                onChanged: (q) => setState(() => list = findCountries(q)),
                style: TextStyle(fontSize: 17, color: ink),
                decoration: InputDecoration(
                  hintText: S.searchCountry,
                  hintStyle: TextStyle(color: muted),
                  prefixIcon: Icon(Icons.search_rounded, color: muted),
                  filled: true,
                  fillColor: kGround,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: list.isEmpty
                  ? Center(child: Text(S.countryNotFound, style: TextStyle(fontSize: 16, color: muted)))
                  : ListView.builder(
                      itemCount: list.length,
                      itemExtent: 54,
                      itemBuilder: (context, i) {
                        final c = list[i];
                        return InkWell(
                          onTap: () => Navigator.pop(context, c),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: Row(
                              children: [
                                Text(c.flag, style: const TextStyle(fontSize: 24)),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Text(
                                    c.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(fontSize: 17, color: ink),
                                  ),
                                ),
                                Text('+${digits(c.code)}', style: TextStyle(fontSize: 16, color: muted)),
                                SizedBox(
                                  width: 30,
                                  child: c.iso == widget.current.iso
                                      ? Icon(Icons.check_rounded, color: kAccent)
                                      : null,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
