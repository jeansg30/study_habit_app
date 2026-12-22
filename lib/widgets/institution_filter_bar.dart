import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:study_habit_app/providers/course_provider.dart';

/// Barra horizontal desplazable para filtrar por institución educativa.
class InstitutionFilterBar extends StatelessWidget {
  const InstitutionFilterBar({
    super.key,
    this.onAddInstitution,
  });

  final VoidCallback? onAddInstitution;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CourseProvider>();
    final institutions = provider.institutions;
    final selected = provider.selectedInstitutionFilter;
    final showUnassigned =
        institutions.isNotEmpty && provider.hasUnassignedCourses;

    if (institutions.isEmpty && onAddInstitution == null) {
      return const SizedBox.shrink();
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          FilterChip(
            label: const Text('Todas'),
            avatar: const Icon(Icons.layers_outlined, size: 16),
            selected: selected == null,
            onSelected: (_) => provider.setInstitutionFilter(null),
          ),
          const SizedBox(width: 8),
          ...institutions.map((inst) {
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: FilterChip(
                avatar: Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: inst.color,
                    shape: BoxShape.circle,
                  ),
                ),
                label: Text(inst.displayTag),
                selected: selected == inst.id,
                onSelected: (_) => provider.setInstitutionFilter(
                  selected == inst.id ? null : inst.id,
                ),
              ),
            );
          }),
          if (showUnassigned)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: FilterChip(
                avatar: const Icon(Icons.book_outlined, size: 16),
                label: const Text('Sin institución'),
                selected: selected == kNoInstitutionFilter,
                onSelected: (_) => provider.setInstitutionFilter(
                  selected == kNoInstitutionFilter
                      ? null
                      : kNoInstitutionFilter,
                ),
              ),
            ),
          if (onAddInstitution != null)
            ActionChip(
              avatar: const Icon(Icons.add, size: 16),
              label: const Text('Institución'),
              onPressed: onAddInstitution,
            ),
        ],
      ),
    );
  }
}
