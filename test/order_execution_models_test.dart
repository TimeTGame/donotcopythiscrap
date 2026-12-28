import 'package:flutter_test/flutter_test.dart';
import 'package:sharix_mobile/src/orders/models/order_execution_models.dart';
import 'package:sharix_mobile/src/orders/models/order_models.dart';

void main() {
  test('creation options keep server template available_actions', () {
    final options = OrderExecutionCreationOptions.fromJson({
      'configured': true,
      'available': true,
      'mode': 'CATALOG',
      'service_id': 7,
      'can_configure_initial_stages': true,
      'can_add_custom_initial_stage': false,
      'can_set_initial_blocking': true,
      'can_reorder_initial_stages': true,
      'stages': [
        {
          'template_public_id': 'allowed',
          'title': 'Allowed',
          'create_by_default': true,
          'available_actions': ['create'],
        },
        {
          'template_public_id': 'locked',
          'title': 'Locked',
          'always_include': true,
          'available_actions': <String>[],
        },
      ],
    });

    expect(options.stages.first.canCreate, isTrue);
    expect(options.stages.last.canCreate, isFalse);
    expect(
      defaultInitialExecutionStages(
        options,
      ).map((item) => item.templatePublicId),
      ['allowed', 'locked'],
    );
  });

  test(
    'CreateOrderDraft distinguishes omitted execution stages from empty selection',
    () {
      const serverControlled = CreateOrderDraft(
        serviceId: 1,
        title: 'Fixed',
        addressStart: 'A',
        addressFinish: 'B',
      );
      const configurableEmpty = CreateOrderDraft(
        serviceId: 1,
        title: 'Catalog',
        addressStart: 'A',
        addressFinish: 'B',
        executionStages: <OrderExecutionInitialStageDraft>[],
      );

      expect(
        serverControlled.toJson().containsKey('execution_stages'),
        isFalse,
      );
      expect(configurableEmpty.toJson()['execution_stages'], isEmpty);
    },
  );

  test('template and custom initial stages serialize server contract', () {
    const draft = CreateOrderDraft(
      serviceId: 1,
      title: 'Dynamic',
      addressStart: 'A',
      addressFinish: 'B',
      executionStages: [
        OrderExecutionInitialStageDraft(
          templatePublicId: 'template-1',
          blocksOrderCompletion: true,
        ),
        OrderExecutionInitialStageDraft(
          title: 'Custom',
          description: 'User supplied',
          blocksOrderCompletion: false,
        ),
      ],
    );

    expect(draft.toJson()['execution_stages'], [
      {'template_public_id': 'template-1', 'blocks_order_completion': true},
      {
        'title': 'Custom',
        'description': 'User supplied',
        'blocks_order_completion': false,
      },
    ]);
  });

  test('runtime snapshot preserves only actions returned by server', () {
    final snapshot = OrderExecutionSnapshot.fromJson({
      'configured': true,
      'available': true,
      'initialized': true,
      'mode': 'DYNAMIC',
      'policy': {
        'mode': 'DYNAMIC',
        'capabilities': {'can_add_stage': true},
        'stages': [
          {
            'template_public_id': 'provider-only',
            'title': 'Provider-only',
            'available_actions': <String>[],
          },
        ],
      },
      'stages': [
        {
          'public_id': 'stage-1',
          'title': 'Stage',
          'status': 'PENDING',
          'available_actions': ['comment'],
          'checklist': [
            {
              'public_id': 'check-1',
              'title': 'Check',
              'status': 'PENDING',
              'available_actions': ['complete_checklist'],
            },
          ],
        },
      ],
      'completion_gate': {'allowed': true},
      'timeline': <Object>[],
    });

    final stage = snapshot.stages.single;
    expect(stage.can('comment'), isTrue);
    expect(stage.can('complete'), isFalse);
    expect(stage.checklist.single.can('complete_checklist'), isTrue);
    expect(snapshot.policy.stages.single.canCreate, isFalse);
  });
}
