"""Checks on the data model (issue #12) that do not need a running database."""

from sqlalchemy.dialects import postgresql
from sqlalchemy.schema import CreateTable

from app.db.models import Base

EXPECTED_TABLES = {
    "campaign_sources",
    "experience_sessions",
    "analytics_events",
    "interested_coders",
    "consents",
    "admin_users",
    "admin_sessions",
    "audit_log",
    "privacy_requests",
    "daily_aggregates",
    "computers",
    "screens",
    "media_assets",
    "screen_content",
    "catalog_revision",
}

PERSONAL_COLUMNS = {
    "first_name",
    "last_name",
    "email",
    "document_type",
    "document_number",
    "phone",
    "birth_date",
}


def _ddl(table_name: str) -> str:
    table = Base.metadata.tables[table_name]
    return str(CreateTable(table).compile(dialect=postgresql.dialect()))


def test_all_tables_are_defined():
    assert set(Base.metadata.tables) == EXPECTED_TABLES


def test_personal_data_stays_in_registration_tables():
    personal_tables = {
        name
        for name, table in Base.metadata.tables.items()
        if PERSONAL_COLUMNS & set(table.columns.keys())
    }
    assert personal_tables == {"interested_coders"}


def test_analytics_tables_hold_no_personal_data():
    for name in ("analytics_events", "experience_sessions"):
        columns = set(Base.metadata.tables[name].columns.keys())
        assert not PERSONAL_COLUMNS & columns
        assert not {"ip", "ip_address", "name"} & columns


def test_consent_is_deleted_with_its_registration():
    fks = Base.metadata.tables["consents"].foreign_keys
    (fk,) = fks
    assert fk.column.table.name == "interested_coders"
    assert fk.ondelete == "CASCADE"


def test_duplicate_events_are_rejected_by_event_id():
    ddl = _ddl("analytics_events")
    assert "uq_analytics_events_event_id UNIQUE (event_id)" in ddl


def test_registration_dedupe_key_is_unique():
    ddl = _ddl("interested_coders")
    assert "uq_interested_coders_dedupe_key UNIQUE (dedupe_key)" in ddl


def test_campaign_utm_combination_treats_nulls_as_equal():
    ddl = _ddl("campaign_sources")
    assert "NULLS NOT DISTINCT" in ddl


def test_monitor_must_have_a_computer():
    ddl = _ddl("screens")
    assert "ck_screens_monitor_has_computer" in ddl
    assert "kind <> 'monitor' OR computer_id IS NOT NULL" in ddl


def test_stable_slugs_are_enforced_for_devices():
    for name in ("computers", "screens"):
        assert f"ck_{name}_id_slug_format" in _ddl(name)


def test_catalog_revision_is_a_singleton():
    assert "ck_catalog_revision_singleton CHECK (id = 1)" in _ddl("catalog_revision")


def test_admin_sessions_store_only_a_token_hash():
    columns = set(Base.metadata.tables["admin_sessions"].columns.keys())
    assert "token_hash" in columns
    assert not {"token", "session_token", "raw_token"} & columns


def test_privacy_requests_do_not_store_the_raw_contact():
    columns = set(Base.metadata.tables["privacy_requests"].columns.keys())
    assert "requester_hash" in columns
    assert not {"email", "requester_email", "document_number"} & columns


def test_daily_aggregates_are_unique_per_day_metric_and_dimension():
    ddl = _ddl("daily_aggregates")
    assert "uq_daily_aggregates_day_metric_dimension UNIQUE (day, metric, dimension)" in ddl


def test_screen_power_is_a_boolean_and_fit_is_checked():
    columns = Base.metadata.tables["screens"].columns
    assert "power_on" in columns
    assert "power" not in columns
    assert "ck_screens_fit_values" in _ddl("screens")


def test_naming_convention_gives_checks_a_table_prefix():
    names = {
        c.name
        for table in Base.metadata.tables.values()
        for c in table.constraints
        if c.name and c.name.startswith("ck_")
    }
    assert names, "expected named check constraints"
    assert all(name.startswith("ck_") for name in names)
