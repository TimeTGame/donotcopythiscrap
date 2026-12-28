import 'package:sharix_mobile/generated/l10n/app_localizations.dart';
import 'package:sharix_mobile/src/core/models/mobile_models.dart';
import 'package:sharix_mobile/src/core/utils/json.dart';

String manifestTerm(
  MobileManifest? manifest,
  String semanticId,
  String form, {
  required String fallback,
  String locale = 'ru',
}) {
  final profile = jsonMap(manifest?.terminology);
  final languageCode =
      locale.trim().replaceAll('_', '-').split('-').first.toLowerCase();

  // Stage-12 terminology profiles predate localization and are therefore
  // treated as Russian presentation aliases. A future locale-aware profile
  // may provide `locales.<language>.terms`; unknown/missing locale aliases
  // must fall back to the localized canonical term instead of leaking a
  // Russian installation alias into an English UI.
  final localizedProfiles = jsonMap(profile['locales']);
  final localizedProfile = jsonMap(localizedProfiles[languageCode]);
  final localizedTerms = jsonMap(localizedProfile['terms']);
  final localizedForms = jsonMap(localizedTerms[semanticId]);
  final localizedValue = jsonString(localizedForms[form]).trim();
  if (localizedValue.isNotEmpty) return localizedValue;

  if (languageCode != 'ru') return fallback;

  final legacyTerms = jsonMap(profile['terms']);
  final legacyForms = jsonMap(legacyTerms[semanticId]);
  final legacyValue = jsonString(legacyForms[form]).trim();
  return legacyValue.isEmpty ? fallback : legacyValue;
}

String mobileTerm(
  MobileManifest? manifest,
  AppLocalizations l10n,
  String semanticId, [
  String form = 'singular',
]) {
  return manifestTerm(
    manifest,
    semanticId,
    form,
    fallback: _localizedCanonicalTerm(l10n, semanticId, form),
    locale: l10n.localeName,
  );
}

String _localizedCanonicalTerm(
  AppLocalizations l10n,
  String semanticId,
  String form,
) {
  final key = '$semanticId.$form';
  return switch (key) {
    'service_category.singular' => l10n.termServiceCategorySingular,
    'service_category.plural' => l10n.termServiceCategoryPlural,
    'service_category.genitive_singular' =>
      l10n.termServiceCategoryGenitiveSingular,
    'service_category.genitive_plural' =>
      l10n.termServiceCategoryGenitivePlural,
    'tariff.singular' => l10n.termTariffSingular,
    'tariff.plural' => l10n.termTariffPlural,
    'tariff.genitive_singular' => l10n.termTariffGenitiveSingular,
    'tariff.genitive_plural' => l10n.termTariffGenitivePlural,
    'executor.singular' => l10n.termExecutorSingular,
    'executor.plural' => l10n.termExecutorPlural,
    'executor.genitive_singular' => l10n.termExecutorGenitiveSingular,
    'executor.genitive_plural' => l10n.termExecutorGenitivePlural,
    'client.singular' => l10n.termClientSingular,
    'client.plural' => l10n.termClientPlural,
    'client.genitive_singular' => l10n.termClientGenitiveSingular,
    'client.genitive_plural' => l10n.termClientGenitivePlural,
    'partner.singular' => l10n.termPartnerSingular,
    'partner.plural' => l10n.termPartnerPlural,
    'partner.genitive_singular' => l10n.termPartnerGenitiveSingular,
    'partner.genitive_plural' => l10n.termPartnerGenitivePlural,
    'company.singular' => l10n.termCompanySingular,
    'company.plural' => l10n.termCompanyPlural,
    'company.genitive_singular' => l10n.termCompanyGenitiveSingular,
    'company.genitive_plural' => l10n.termCompanyGenitivePlural,
    'corporate_client.singular' => l10n.termCorporateClientSingular,
    'corporate_client.plural' => l10n.termCorporateClientPlural,
    'corporate_client.genitive_singular' =>
      l10n.termCorporateClientGenitiveSingular,
    'corporate_client.genitive_plural' =>
      l10n.termCorporateClientGenitivePlural,
    'service_offer.singular' => l10n.termServiceOfferSingular,
    'service_offer.plural' => l10n.termServiceOfferPlural,
    'service_offer.genitive_singular' => l10n.termServiceOfferGenitiveSingular,
    'service_offer.genitive_plural' => l10n.termServiceOfferGenitivePlural,
    'recipient.singular' => l10n.termRecipientSingular,
    'recipient.plural' => l10n.termRecipientPlural,
    'recipient.genitive_singular' => l10n.termRecipientGenitiveSingular,
    'recipient.genitive_plural' => l10n.termRecipientGenitivePlural,
    'service.singular' => l10n.termServiceSingular,
    'service.plural' => l10n.termServicePlural,
    'service.genitive_singular' => l10n.termServiceGenitiveSingular,
    'service.genitive_plural' => l10n.termServiceGenitivePlural,
    'metaservice.singular' => l10n.termMetaserviceSingular,
    'metaservice.plural' => l10n.termMetaservicePlural,
    'metaservice.genitive_singular' => l10n.termMetaserviceGenitiveSingular,
    'metaservice.genitive_plural' => l10n.termMetaserviceGenitivePlural,
    'resource.singular' => l10n.termResourceSingular,
    'resource.plural' => l10n.termResourcePlural,
    'resource.genitive_singular' => l10n.termResourceGenitiveSingular,
    'resource.genitive_plural' => l10n.termResourceGenitivePlural,
    'tariff_type.singular' => l10n.termTariffTypeSingular,
    'tariff_type.plural' => l10n.termTariffTypePlural,
    'tariff_type.genitive_singular' => l10n.termTariffTypeGenitiveSingular,
    'tariff_type.genitive_plural' => l10n.termTariffTypeGenitivePlural,
    'service_item.singular' => l10n.termServiceItemSingular,
    'service_item.plural' => l10n.termServiceItemPlural,
    'service_item.genitive_singular' => l10n.termServiceItemGenitiveSingular,
    'service_item.genitive_plural' => l10n.termServiceItemGenitivePlural,
    _ => semanticId,
  };
}
