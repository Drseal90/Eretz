# ERETZ Shared

**Статус:** граница архитектуры, независимые схемы ещё не реализованы и не навязываются действующим сохранениям.

Предлагаемые контракты: SceneSnapshot / SiteDescriptor, SourceRef / Claim / ReconstructionVersion, AssetManifest, EnvironmentState, EngineCapabilities, ScenarioProfile. Версия, стабильные ID, единицы, схема координат, система времени, provenance и статус достоверности. Explicit adapter для игровых миров 7/8; никакого автоматического преобразования их save-файлов. Никаких ссылок на game/ UI, balance или AI-провайдера из shared.
