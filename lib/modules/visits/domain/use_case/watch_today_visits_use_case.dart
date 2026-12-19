import '../../../../core/use_case/use_case.dart';
import '../entities/visit.dart';
import '../repository/visit_repository.dart';

class WatchTodayVisitsUseCase
    implements UseCase<Stream<List<Visit>>, NoParams> {
  const WatchTodayVisitsUseCase({required this._repository});

  final VisitRepository _repository;

  @override
  Stream<List<Visit>> call(NoParams params) => _repository.watchTodayVisits();
}
