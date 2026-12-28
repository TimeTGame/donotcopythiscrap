import 'package:sharix_mobile/src/core/utils/json.dart';

List<String> _stringList(Object? value) => [
  for (final item in jsonList(value))
    if (jsonString(item).trim().isNotEmpty)
      jsonString(item).trim().toLowerCase(),
];

int? _nullableInt(Object? value) {
  if (value == null || value == '') return null;
  if (value is int) return value;
  return int.tryParse(value.toString());
}

class OrderExecutionTemplateOption {
  const OrderExecutionTemplateOption({
    required this.templatePublicId,
    required this.code,
    required this.title,
    required this.description,
    required this.sortOrder,
    required this.createByDefault,
    required this.alwaysInclude,
    required this.blocksOrderCompletionByDefault,
    required this.allowMultiple,
    required this.maxOccurrences,
    required this.availableActions,
  });

  factory OrderExecutionTemplateOption.fromJson(Map<String, dynamic> json) =>
      OrderExecutionTemplateOption(
        templatePublicId: jsonString(json['template_public_id']),
        code: jsonString(json['code']),
        title: jsonString(json['title']),
        description: jsonString(json['description']),
        sortOrder: jsonInt(json['sort_order']),
        createByDefault: jsonBool(json['create_by_default']),
        alwaysInclude: jsonBool(json['always_include']),
        blocksOrderCompletionByDefault: jsonBool(
          json['blocks_order_completion_by_default'],
        ),
        allowMultiple: jsonBool(json['allow_multiple']),
        maxOccurrences: _nullableInt(json['max_occurrences']),
        availableActions: _stringList(json['available_actions']),
      );

  final String templatePublicId;
  final String code;
  final String title;
  final String description;
  final int sortOrder;
  final bool createByDefault;
  final bool alwaysInclude;
  final bool blocksOrderCompletionByDefault;
  final bool allowMultiple;
  final int? maxOccurrences;
  final List<String> availableActions;

  bool get canCreate => availableActions.contains('create');
}

class OrderExecutionInitialStageDraft {
  const OrderExecutionInitialStageDraft({
    this.templatePublicId,
    this.title = '',
    this.description = '',
    this.blocksOrderCompletion,
  });

  final String? templatePublicId;
  final String title;
  final String description;
  final bool? blocksOrderCompletion;

  bool get isCustom => (templatePublicId ?? '').isEmpty;

  OrderExecutionInitialStageDraft copyWith({
    String? templatePublicId,
    String? title,
    String? description,
    bool? blocksOrderCompletion,
    bool clearBlocking = false,
  }) => OrderExecutionInitialStageDraft(
    templatePublicId: templatePublicId ?? this.templatePublicId,
    title: title ?? this.title,
    description: description ?? this.description,
    blocksOrderCompletion:
        clearBlocking
            ? null
            : (blocksOrderCompletion ?? this.blocksOrderCompletion),
  );

  Map<String, dynamic> toJson() => {
    if ((templatePublicId ?? '').isNotEmpty)
      'template_public_id': templatePublicId,
    if (isCustom) 'title': title.trim(),
    if (isCustom && description.trim().isNotEmpty)
      'description': description.trim(),
    if (blocksOrderCompletion != null)
      'blocks_order_completion': blocksOrderCompletion,
  };
}

class OrderExecutionCreationOptions {
  const OrderExecutionCreationOptions({
    required this.configured,
    required this.available,
    required this.mode,
    required this.planTitle,
    required this.serviceId,
    required this.canConfigureInitialStages,
    required this.canAddCustomInitialStage,
    required this.canSetInitialBlocking,
    required this.canReorderInitialStages,
    required this.defaultDynamicStageBlocksCompletion,
    required this.maxStageCount,
    required this.stages,
  });

  factory OrderExecutionCreationOptions.fromJson(
    Map<String, dynamic> json,
  ) => OrderExecutionCreationOptions(
    configured: jsonBool(json['configured']),
    available: jsonBool(json['available']),
    mode: jsonString(json['mode'], 'NONE').toUpperCase(),
    planTitle: jsonString(json['plan_title']),
    serviceId: _nullableInt(json['service_id']),
    canConfigureInitialStages: jsonBool(json['can_configure_initial_stages']),
    canAddCustomInitialStage: jsonBool(json['can_add_custom_initial_stage']),
    canSetInitialBlocking: jsonBool(json['can_set_initial_blocking']),
    canReorderInitialStages: jsonBool(json['can_reorder_initial_stages']),
    defaultDynamicStageBlocksCompletion: jsonBool(
      json['default_dynamic_stage_blocks_completion'],
    ),
    maxStageCount: _nullableInt(json['max_stage_count']),
    stages: [
      for (final item in jsonList(json['stages']))
        OrderExecutionTemplateOption.fromJson(jsonMap(item)),
    ],
  );

  static const unavailable = OrderExecutionCreationOptions(
    configured: false,
    available: false,
    mode: 'NONE',
    planTitle: '',
    serviceId: null,
    canConfigureInitialStages: false,
    canAddCustomInitialStage: false,
    canSetInitialBlocking: false,
    canReorderInitialStages: false,
    defaultDynamicStageBlocksCompletion: false,
    maxStageCount: null,
    stages: [],
  );

  final bool configured;
  final bool available;
  final String mode;
  final String planTitle;
  final int? serviceId;
  final bool canConfigureInitialStages;
  final bool canAddCustomInitialStage;
  final bool canSetInitialBlocking;
  final bool canReorderInitialStages;
  final bool defaultDynamicStageBlocksCompletion;
  final int? maxStageCount;
  final List<OrderExecutionTemplateOption> stages;

  bool get canEditInitialStages =>
      configured && available && canConfigureInitialStages;

  OrderExecutionTemplateOption? template(String? publicId) {
    if (publicId == null || publicId.isEmpty) return null;
    for (final item in stages) {
      if (item.templatePublicId == publicId) return item;
    }
    return null;
  }
}

List<OrderExecutionInitialStageDraft> defaultInitialExecutionStages(
  OrderExecutionCreationOptions options,
) {
  if (!options.configured || !options.available) return const [];
  final result = <OrderExecutionInitialStageDraft>[];
  for (final template in options.stages) {
    if (options.mode == 'FIXED' ||
        template.alwaysInclude ||
        template.createByDefault) {
      result.add(
        OrderExecutionInitialStageDraft(
          templatePublicId: template.templatePublicId,
        ),
      );
    }
  }
  if (!options.canReorderInitialStages) {
    result.sort((left, right) {
      final leftOrder =
          options.template(left.templatePublicId)?.sortOrder ?? 0x3fffffff;
      final rightOrder =
          options.template(right.templatePublicId)?.sortOrder ?? 0x3fffffff;
      return leftOrder.compareTo(rightOrder);
    });
  }
  return result;
}

class OrderExecutionCapabilities {
  const OrderExecutionCapabilities({
    required this.canAddStage,
    required this.canAddCustomStage,
    required this.canSetBlocking,
    required this.canReorderStages,
    required this.canCompleteStage,
  });

  factory OrderExecutionCapabilities.fromJson(Map<String, dynamic> json) =>
      OrderExecutionCapabilities(
        canAddStage: jsonBool(json['can_add_stage']),
        canAddCustomStage: jsonBool(json['can_add_custom_stage']),
        canSetBlocking: jsonBool(json['can_set_blocking']),
        canReorderStages: jsonBool(json['can_reorder_stages']),
        canCompleteStage: jsonBool(json['can_complete_stage']),
      );

  static const none = OrderExecutionCapabilities(
    canAddStage: false,
    canAddCustomStage: false,
    canSetBlocking: false,
    canReorderStages: false,
    canCompleteStage: false,
  );

  final bool canAddStage;
  final bool canAddCustomStage;
  final bool canSetBlocking;
  final bool canReorderStages;
  final bool canCompleteStage;
}

class OrderExecutionPolicy {
  const OrderExecutionPolicy({
    required this.mode,
    required this.planTitle,
    required this.maxStageCount,
    required this.capabilities,
    required this.stages,
  });

  factory OrderExecutionPolicy.fromJson(Map<String, dynamic> json) =>
      OrderExecutionPolicy(
        mode: jsonString(json['mode'], 'NONE').toUpperCase(),
        planTitle: jsonString(json['plan_title']),
        maxStageCount: _nullableInt(json['max_stage_count']),
        capabilities: OrderExecutionCapabilities.fromJson(
          jsonMap(json['capabilities']),
        ),
        stages: [
          for (final item in jsonList(json['stages']))
            OrderExecutionTemplateOption.fromJson(jsonMap(item)),
        ],
      );

  static const empty = OrderExecutionPolicy(
    mode: 'NONE',
    planTitle: '',
    maxStageCount: null,
    capabilities: OrderExecutionCapabilities.none,
    stages: [],
  );

  final String mode;
  final String planTitle;
  final int? maxStageCount;
  final OrderExecutionCapabilities capabilities;
  final List<OrderExecutionTemplateOption> stages;
}

class OrderExecutionChecklistItem {
  const OrderExecutionChecklistItem({
    required this.publicId,
    required this.code,
    required this.title,
    required this.description,
    required this.status,
    required this.resultTypeCode,
    required this.resultData,
    required this.required,
    required this.sortOrder,
    required this.availableActions,
  });

  factory OrderExecutionChecklistItem.fromJson(Map<String, dynamic> json) =>
      OrderExecutionChecklistItem(
        publicId: jsonString(json['public_id']),
        code: jsonString(json['code']),
        title: jsonString(json['title']),
        description: jsonString(json['description']),
        status: jsonString(json['status'], 'PENDING').toUpperCase(),
        resultTypeCode: jsonString(json['result_type_code']),
        resultData: jsonMap(json['result_data']),
        required: jsonBool(json['is_required'], true),
        sortOrder: jsonInt(json['sort_order']),
        availableActions: _stringList(json['available_actions']),
      );

  final String publicId;
  final String code;
  final String title;
  final String description;
  final String status;
  final String resultTypeCode;
  final Map<String, dynamic> resultData;
  final bool required;
  final int sortOrder;
  final List<String> availableActions;

  bool can(String action) => availableActions.contains(action.toLowerCase());
}

class OrderExecutionComment {
  const OrderExecutionComment({
    required this.publicId,
    required this.body,
    required this.authorId,
    required this.createdAt,
  });

  factory OrderExecutionComment.fromJson(Map<String, dynamic> json) =>
      OrderExecutionComment(
        publicId: jsonString(json['public_id']),
        body: jsonString(json['body']),
        authorId: _nullableInt(json['author_id']),
        createdAt: jsonDate(json['created_at']),
      );

  final String publicId;
  final String body;
  final int? authorId;
  final DateTime? createdAt;
}

class OrderExecutionPlace {
  const OrderExecutionPlace({
    required this.publicId,
    required this.label,
    required this.address,
    required this.instructions,
  });

  factory OrderExecutionPlace.fromJson(Map<String, dynamic> json) =>
      OrderExecutionPlace(
        publicId: jsonString(json['public_id']),
        label: jsonString(json['label']),
        address: jsonString(json['address']),
        instructions: jsonString(json['instructions']),
      );

  final String publicId;
  final String label;
  final String address;
  final String instructions;
}

class OrderExecutionStage {
  const OrderExecutionStage({
    required this.publicId,
    required this.templatePublicId,
    required this.title,
    required this.description,
    required this.status,
    required this.completed,
    required this.blocksOrderCompletion,
    required this.source,
    required this.visibilityCode,
    required this.sortOrder,
    required this.createdAt,
    required this.completedAt,
    required this.checklist,
    required this.comments,
    required this.places,
    required this.availableActions,
  });

  factory OrderExecutionStage.fromJson(Map<String, dynamic> json) =>
      OrderExecutionStage(
        publicId: jsonString(json['public_id']),
        templatePublicId: jsonString(json['template_public_id']),
        title: jsonString(json['title']),
        description: jsonString(json['description']),
        status: jsonString(json['status'], 'PENDING').toUpperCase(),
        completed: jsonBool(json['is_completed']),
        blocksOrderCompletion: jsonBool(json['blocks_order_completion']),
        source: jsonString(json['source']),
        visibilityCode: jsonString(json['visibility_code']),
        sortOrder: jsonInt(json['sort_order']),
        createdAt: jsonDate(json['created_at']),
        completedAt: jsonDate(json['completed_at']),
        checklist: [
          for (final item in jsonList(json['checklist']))
            OrderExecutionChecklistItem.fromJson(jsonMap(item)),
        ],
        comments: [
          for (final item in jsonList(json['comments']))
            OrderExecutionComment.fromJson(jsonMap(item)),
        ],
        places: [
          for (final item in jsonList(json['places']))
            OrderExecutionPlace.fromJson(jsonMap(item)),
        ],
        availableActions: _stringList(json['available_actions']),
      );

  final String publicId;
  final String templatePublicId;
  final String title;
  final String description;
  final String status;
  final bool completed;
  final bool blocksOrderCompletion;
  final String source;
  final String visibilityCode;
  final int sortOrder;
  final DateTime? createdAt;
  final DateTime? completedAt;
  final List<OrderExecutionChecklistItem> checklist;
  final List<OrderExecutionComment> comments;
  final List<OrderExecutionPlace> places;
  final List<String> availableActions;

  bool can(String action) => availableActions.contains(action.toLowerCase());
}

class OrderExecutionCompletionGate {
  const OrderExecutionCompletionGate({
    required this.allowed,
    required this.reason,
    required this.blockingStages,
  });

  factory OrderExecutionCompletionGate.fromJson(Map<String, dynamic> json) =>
      OrderExecutionCompletionGate(
        allowed: jsonBool(json['allowed'], true),
        reason: jsonString(json['reason']),
        blockingStages: [
          for (final item in jsonList(json['blocking_stages']))
            Map<String, dynamic>.from(jsonMap(item)),
        ],
      );

  static const open = OrderExecutionCompletionGate(
    allowed: true,
    reason: '',
    blockingStages: [],
  );

  final bool allowed;
  final String reason;
  final List<Map<String, dynamic>> blockingStages;
}

class OrderExecutionTimelineEntry {
  const OrderExecutionTimelineEntry({
    required this.occurredAt,
    required this.kind,
    required this.publicId,
    required this.title,
    required this.body,
    required this.payload,
  });

  factory OrderExecutionTimelineEntry.fromJson(Map<String, dynamic> json) =>
      OrderExecutionTimelineEntry(
        occurredAt: jsonDate(json['occurred_at']),
        kind: jsonString(json['kind']),
        publicId: jsonString(json['public_id']),
        title: jsonString(json['title']),
        body: jsonString(json['body']),
        payload: jsonMap(json['payload']),
      );

  final DateTime? occurredAt;
  final String kind;
  final String publicId;
  final String title;
  final String body;
  final Map<String, dynamic> payload;
}

class OrderExecutionArtifact {
  const OrderExecutionArtifact({
    required this.publicId,
    required this.title,
    required this.typeCode,
    required this.ownerSide,
    required this.filename,
    required this.mediaType,
    required this.downloadAvailable,
    required this.apiDownloadUrl,
  });

  factory OrderExecutionArtifact.fromJson(Map<String, dynamic> json) =>
      OrderExecutionArtifact(
        publicId: jsonString(json['public_id']),
        title: jsonString(json['title']),
        typeCode: jsonString(json['type_code']),
        ownerSide: jsonString(json['owner_side']).toUpperCase(),
        filename: jsonString(json['filename']),
        mediaType: jsonString(json['media_type']),
        downloadAvailable: jsonBool(json['download_available']),
        apiDownloadUrl: jsonString(json['api_download_url']),
      );

  final String publicId;
  final String title;
  final String typeCode;
  final String ownerSide;
  final String filename;
  final String mediaType;
  final bool downloadAvailable;
  final String apiDownloadUrl;
}

class OrderExecutionCorrespondence {
  const OrderExecutionCorrespondence({
    required this.publicId,
    required this.subject,
    required this.body,
    required this.direction,
    required this.channelCode,
    required this.statusCode,
    required this.sentAt,
    required this.receivedAt,
    required this.attachments,
  });

  factory OrderExecutionCorrespondence.fromJson(Map<String, dynamic> json) =>
      OrderExecutionCorrespondence(
        publicId: jsonString(json['public_id']),
        subject: jsonString(json['subject']),
        body: jsonString(json['body']),
        direction: jsonString(json['direction']).toUpperCase(),
        channelCode: jsonString(json['channel_code']),
        statusCode: jsonString(json['status_code']),
        sentAt: jsonDate(json['sent_at']),
        receivedAt: jsonDate(json['received_at']),
        attachments: [
          for (final item in jsonList(json['attachments']))
            OrderExecutionArtifact.fromJson(jsonMap(jsonMap(item)['artifact'])),
        ],
      );

  final String publicId;
  final String subject;
  final String body;
  final String direction;
  final String channelCode;
  final String statusCode;
  final DateTime? sentAt;
  final DateTime? receivedAt;
  final List<OrderExecutionArtifact> attachments;
}

class OrderExecutionAdditionalCost {
  const OrderExecutionAdditionalCost({
    required this.publicId,
    required this.kind,
    required this.amount,
    required this.currency,
    required this.compensationStatus,
    required this.compensationReference,
    required this.evidence,
  });

  factory OrderExecutionAdditionalCost.fromJson(Map<String, dynamic> json) =>
      OrderExecutionAdditionalCost(
        publicId: jsonString(json['public_id']),
        kind: jsonString(json['kind']),
        amount: jsonString(json['amount']),
        currency: jsonString(json['currency']),
        compensationStatus: jsonString(json['compensation_status']),
        compensationReference: jsonString(json['compensation_reference']),
        evidence: [
          for (final item in jsonList(json['evidence']))
            OrderExecutionArtifact.fromJson(jsonMap(jsonMap(item)['artifact'])),
        ],
      );

  final String publicId;
  final String kind;
  final String amount;
  final String currency;
  final String compensationStatus;
  final String compensationReference;
  final List<OrderExecutionArtifact> evidence;
}

class OrderExecutionRelated {
  const OrderExecutionRelated({
    required this.artifacts,
    required this.correspondence,
    required this.additionalCosts,
  });

  factory OrderExecutionRelated.fromJson(Map<String, dynamic> json) =>
      OrderExecutionRelated(
        artifacts: [
          for (final item in jsonList(json['artifacts']))
            OrderExecutionArtifact.fromJson(jsonMap(item)),
        ],
        correspondence: [
          for (final item in jsonList(json['correspondence']))
            OrderExecutionCorrespondence.fromJson(jsonMap(item)),
        ],
        additionalCosts: [
          for (final item in jsonList(json['additional_costs']))
            OrderExecutionAdditionalCost.fromJson(jsonMap(item)),
        ],
      );

  static const empty = OrderExecutionRelated(
    artifacts: [],
    correspondence: [],
    additionalCosts: [],
  );

  final List<OrderExecutionArtifact> artifacts;
  final List<OrderExecutionCorrespondence> correspondence;
  final List<OrderExecutionAdditionalCost> additionalCosts;
}

class OrderExecutionSnapshot {
  const OrderExecutionSnapshot({
    required this.configured,
    required this.available,
    required this.initialized,
    required this.mode,
    required this.workspacePublicId,
    required this.policy,
    required this.stages,
    required this.completionGate,
    required this.timeline,
    required this.related,
  });

  factory OrderExecutionSnapshot.fromJson(Map<String, dynamic> json) =>
      OrderExecutionSnapshot(
        configured: jsonBool(json['configured']),
        available: jsonBool(json['available']),
        initialized: jsonBool(json['initialized']),
        mode: jsonString(json['mode'], 'NONE').toUpperCase(),
        workspacePublicId: jsonString(json['workspace_public_id']),
        policy:
            jsonMap(json['policy']).isEmpty
                ? OrderExecutionPolicy.empty
                : OrderExecutionPolicy.fromJson(jsonMap(json['policy'])),
        stages: [
          for (final item in jsonList(json['stages']))
            OrderExecutionStage.fromJson(jsonMap(item)),
        ],
        completionGate: OrderExecutionCompletionGate.fromJson(
          jsonMap(json['completion_gate']),
        ),
        timeline: [
          for (final item in jsonList(json['timeline']))
            OrderExecutionTimelineEntry.fromJson(jsonMap(item)),
        ],
        related:
            jsonMap(json['related']).isEmpty
                ? OrderExecutionRelated.empty
                : OrderExecutionRelated.fromJson(jsonMap(json['related'])),
      );

  final bool configured;
  final bool available;
  final bool initialized;
  final String mode;
  final String workspacePublicId;
  final OrderExecutionPolicy policy;
  final List<OrderExecutionStage> stages;
  final OrderExecutionCompletionGate completionGate;
  final List<OrderExecutionTimelineEntry> timeline;
  final OrderExecutionRelated related;
}
