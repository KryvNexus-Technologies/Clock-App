import 'package:clock_core/clock_core.dart';
import 'package:material_ui/material_ui.dart';

import '../state/world_clock_controller.dart';

/// Searchable list of catalogue cities that can be pinned to the world clock.
class AddCityScreen extends StatefulWidget {
  const AddCityScreen({super.key, required this.controller});

  final WorldClockController controller;

  @override
  State<AddCityScreen> createState() => _AddCityScreenState();
}

class _AddCityScreenState extends State<AddCityScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final results = searchWorldClockCities(_query);
        final theme = Theme.of(context);

        return Scaffold(
          appBar: AppBar(title: const Text('Add city')),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: TextField(
                  autofocus: true,
                  textInputAction: TextInputAction.search,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    hintText: 'Search city, country or time zone',
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (value) {
                    setState(() => _query = value);
                  },
                ),
              ),
              Expanded(
                child: results.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            'No cities match "$_query".',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyLarge?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      )
                    : ListView.builder(
                        itemCount: results.length,
                        itemBuilder: (context, index) {
                          final city = results[index];
                          final alreadyAdded = widget.controller.contains(
                            city.id,
                          );
                          return ListTile(
                            leading: CircleAvatar(
                              backgroundColor:
                                  theme.colorScheme.secondaryContainer,
                              foregroundColor:
                                  theme.colorScheme.onSecondaryContainer,
                              child: const Icon(Icons.location_city_outlined),
                            ),
                            title: Text(city.name),
                            subtitle: Text(
                              '${city.country} · ${city.timeZone}',
                            ),
                            trailing: Icon(
                              alreadyAdded ? Icons.check : Icons.add,
                            ),
                            enabled: !alreadyAdded,
                            onTap: alreadyAdded
                                ? null
                                : () {
                                    widget.controller.addCity(city);
                                    Navigator.of(context).pop();
                                  },
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}
