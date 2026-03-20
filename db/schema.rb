# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[7.2].define(version: 2026_03_20_142925) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "plpgsql"

  create_table "active_storage_attachments", force: :cascade do |t|
    t.string "name", null: false
    t.string "record_type", null: false
    t.bigint "record_id", null: false
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.string "key", null: false
    t.string "filename", null: false
    t.string "content_type"
    t.text "metadata"
    t.string "service_name", null: false
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.datetime "created_at", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "actors", force: :cascade do |t|
    t.integer "github_id", null: false
    t.string "login", null: false
    t.string "display_name"
    t.string "avatar_url"
    t.jsonb "raw_payload", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["github_id"], name: "index_actors_on_github_id", unique: true
    t.index ["login"], name: "index_actors_on_login"
  end

  create_table "admins", force: :cascade do |t|
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "reset_password_token"
    t.datetime "reset_password_sent_at"
    t.datetime "remember_created_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "otp_secret"
    t.string "otp_method"
    t.boolean "otp_required", default: false
    t.text "otp_backup_codes", default: [], array: true
    t.string "otp_email_code"
    t.datetime "otp_email_code_sent_at"
    t.index ["email"], name: "index_admins_on_email", unique: true
    t.index ["reset_password_token"], name: "index_admins_on_reset_password_token", unique: true
  end

  create_table "awards", force: :cascade do |t|
    t.string "award_name"
    t.string "award_start_month"
    t.string "award_start_year"
    t.string "award_description"
    t.bigint "provider_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["provider_id"], name: "index_awards_for_resume_on_provider_id"
    t.index ["provider_id"], name: "index_awards_on_provider_id"
  end

  create_table "certification_licenses", force: :cascade do |t|
    t.string "certification_name"
    t.boolean "expires", default: false
    t.string "cert_start_month"
    t.string "cert_start_year"
    t.string "cert_end_month"
    t.string "cert_end_year"
    t.string "certification_link"
    t.string "cert_description"
    t.bigint "provider_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["provider_id"], name: "index_certification_license_for_resume_on_provider_id"
    t.index ["provider_id"], name: "index_certification_licenses_on_provider_id"
  end

  create_table "cms_admins", force: :cascade do |t|
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "reset_password_token"
    t.datetime "reset_password_sent_at"
    t.datetime "remember_created_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_cms_admins_on_email", unique: true
    t.index ["reset_password_token"], name: "index_cms_admins_on_reset_password_token", unique: true
  end

  create_table "companies", force: :cascade do |t|
    t.string "name"
    t.string "employer_type"
    t.string "details"
    t.string "website"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "phone"
    t.string "email"
    t.boolean "for_signup", default: false
  end

  create_table "contact_informations", force: :cascade do |t|
    t.string "first_name"
    t.string "last_name"
    t.string "headline"
    t.string "email", default: "", null: false
    t.string "phone"
    t.string "street"
    t.string "city"
    t.string "state"
    t.string "zip"
    t.boolean "relocate", default: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "provider_id", null: false
    t.string "summary"
    t.boolean "show_phone", default: false, null: false
    t.index ["provider_id"], name: "index_contact_information_for_resume_on_provider_id"
    t.index ["provider_id"], name: "index_contact_informations_on_provider_id"
  end

  create_table "education_information", force: :cascade do |t|
    t.string "level_of_education"
    t.string "field_of_study"
    t.string "school_name"
    t.string "country"
    t.string "city_state"
    t.string "start_month"
    t.string "start_year"
    t.string "end_month"
    t.string "end_year"
    t.string "additional_details"
    t.boolean "currently_enrolled"
    t.bigint "provider_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["provider_id"], name: "index_education_information_on_provider_id"
    t.index ["provider_id"], name: "index_provider_id_for_experience"
  end

  create_table "favorite_jobs", force: :cascade do |t|
    t.bigint "provider_id"
    t.bigint "job_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["job_id"], name: "index_favorite_jobs_on_job_id"
    t.index ["provider_id"], name: "index_favorite_jobs_on_provider_id"
  end

  create_table "guest_job_applications", force: :cascade do |t|
    t.bigint "job_id"
    t.string "first_name"
    t.string "last_name"
    t.string "email"
    t.string "phone"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["job_id"], name: "index_guest_job_applications_on_job_id"
  end

  create_table "ingestion_cursors", force: :cascade do |t|
    t.string "key", null: false
    t.string "value"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["key"], name: "index_ingestion_cursors_on_key", unique: true
  end

  create_table "job_applications", force: :cascade do |t|
    t.bigint "provider_id"
    t.bigint "job_id"
    t.string "city"
    t.string "state"
    t.string "zip"
    t.string "phone"
    t.string "title"
    t.string "specialty"
    t.string "state_licenses", default: [], array: true
    t.string "assignment", default: [], array: true
    t.string "geographic_preferences", default: [], array: true
    t.string "npi_state_license_number"
    t.string "profile_link"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["job_id"], name: "index_job_applications_on_job_id"
    t.index ["provider_id"], name: "index_job_applications_on_provider_id"
  end

  create_table "job_daily_stats", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.date "stat_date", null: false
    t.integer "impressions", default: 0
    t.integer "clicks", default: 0
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["job_id", "stat_date"], name: "index_job_daily_stats_on_job_id_and_stat_date", unique: true
    t.index ["job_id"], name: "index_job_daily_stats_on_job_id"
    t.index ["stat_date"], name: "index_job_daily_stats_on_stat_date"
  end

  create_table "jobs", force: :cascade do |t|
    t.string "title"
    t.string "specialty", default: [], array: true
    t.string "profession", default: [], array: true
    t.string "state"
    t.string "assignment", default: [], array: true
    t.string "facility", default: [], array: true
    t.datetime "posted_at", null: false
    t.decimal "min_hourly_rate", precision: 10, scale: 2
    t.text "description"
    t.text "reference_number"
    t.string "street"
    t.string "city"
    t.string "zip"
    t.string "employment_type", default: [], array: true
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "recruiter_id"
    t.text "requirements"
    t.string "board_certification"
    t.string "facility_name"
    t.text "notes"
    t.integer "views_count", default: 0
    t.integer "applications_count", default: 0
    t.integer "views_count_increase", default: 0
    t.integer "prior_views_count", default: 1
    t.integer "applications_count_increase", default: 0
    t.integer "prior_applications_count", default: 1
    t.string "credentialing_time"
    t.string "target_start_date"
    t.string "any_state_licenses"
    t.string "rate_unit"
    t.integer "impressions_count", default: 0, null: false
    t.integer "source", default: 0, null: false
    t.index ["source"], name: "index_jobs_on_source"
  end

  create_table "languages", force: :cascade do |t|
    t.string "language_name"
    t.string "proficiency"
    t.bigint "provider_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["provider_id"], name: "index_languages_for_resume_on_provider_id"
    t.index ["provider_id"], name: "index_languages_on_provider_id"
  end

  create_table "locums_logs", force: :cascade do |t|
    t.string "recruiter"
    t.string "recruiter_phone"
    t.string "recruiter_email"
    t.boolean "multiple_contacts", default: false
    t.string "facility_name"
    t.string "facility_city"
    t.string "facility_state"
    t.string "facility_phone"
    t.string "website"
    t.string "facility_contact"
    t.string "management_group"
    t.string "role_title"
    t.string "role_description"
    t.string "role_start_date"
    t.string "role_end_date"
    t.integer "rate"
    t.boolean "travel_included", default: false
    t.boolean "lodging_included", default: false
    t.string "role_notes"
    t.string "pitch_date"
    t.boolean "permission_to_present", default: false
    t.string "site_decline"
    t.boolean "site_interview", default: false
    t.string "site_date"
    t.string "site_contact"
    t.boolean "site_decision", default: false
    t.boolean "position_accepted", default: false
    t.string "position_reason"
    t.boolean "references", default: false
    t.bigint "provider_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "locum_id"
    t.string "agency"
    t.string "specialty"
    t.index ["locum_id"], name: "index_locums_logs_on_locum_id"
    t.index ["provider_id"], name: "index_locums_log_on_provider_id"
  end

  create_table "pages", force: :cascade do |t|
    t.string "title"
    t.string "description"
    t.string "headline"
    t.string "headline_img"
    t.string "headline_content"
    t.string "sub_title"
    t.string "sub_title_img"
    t.string "sub_title_content"
    t.string "testimonial"
    t.string "slug"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "professional_details", force: :cascade do |t|
    t.string "title"
    t.string "assignment_type"
    t.string "specialty"
    t.string "state_licenses", default: [], array: true
    t.string "npi_state_license_number"
    t.bigint "provider_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "geographic_preferences", default: [], array: true
    t.index ["provider_id"], name: "index_professional_details_on_provider_id"
  end

  create_table "professional_references", force: :cascade do |t|
    t.string "first_name"
    t.string "last_name"
    t.string "phone"
    t.string "email", default: "", null: false
    t.string "company"
    t.bigint "locum_id"
    t.bigint "provider_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "selected_for_cv", default: false, null: false
    t.index ["locum_id"], name: "index_from_locum_id"
    t.index ["provider_id"], name: "indexes_locums_log_on_provider_id"
  end

  create_table "providers", force: :cascade do |t|
    t.string "first_name"
    t.string "last_name"
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "reset_password_token"
    t.datetime "reset_password_sent_at"
    t.datetime "remember_created_at"
    t.string "confirmation_token"
    t.datetime "confirmed_at"
    t.datetime "confirmation_sent_at"
    t.string "unconfirmed_email"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "terms_accepted", default: false
    t.string "state"
    t.string "city"
    t.string "zip"
    t.string "phone"
    t.string "signup_status"
    t.string "profile_link"
    t.datetime "last_login_at"
    t.boolean "resume_created", default: false, null: false
    t.string "otp_secret"
    t.string "otp_method"
    t.boolean "otp_required", default: false
    t.text "otp_backup_codes", default: [], array: true
    t.string "otp_email_code"
    t.datetime "otp_email_code_sent_at"
    t.boolean "access_disabled", default: false, null: false
    t.index ["email"], name: "index_providers_on_email", unique: true
    t.index ["reset_password_token"], name: "index_providers_on_reset_password_token", unique: true
  end

  create_table "publications", force: :cascade do |t|
    t.string "publication_name"
    t.string "publication_link"
    t.string "publication_description"
    t.string "publication_start_month"
    t.string "publication_start_year"
    t.bigint "provider_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["provider_id"], name: "index_publications_for_resume_on_provider_id"
    t.index ["provider_id"], name: "index_publications_on_provider_id"
  end

  create_table "push_events", force: :cascade do |t|
    t.string "github_id", null: false
    t.string "repo_id", null: false
    t.bigint "push_id", null: false
    t.string "ref", null: false
    t.string "head", null: false
    t.string "before", null: false
    t.jsonb "raw_payload", null: false
    t.bigint "actor_id"
    t.bigint "repository_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["created_at"], name: "index_push_events_on_created_at"
    t.index ["github_id"], name: "index_push_events_on_github_id", unique: true
    t.index ["ref"], name: "index_push_events_on_ref"
    t.index ["repo_id"], name: "index_push_events_on_repo_id"
  end

  create_table "recruiters", force: :cascade do |t|
    t.string "first_name"
    t.string "last_name"
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "reset_password_token"
    t.datetime "reset_password_sent_at"
    t.datetime "remember_created_at"
    t.string "confirmation_token"
    t.datetime "confirmed_at"
    t.datetime "confirmation_sent_at"
    t.string "unconfirmed_email"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "terms_accepted", default: false
    t.string "phone"
    t.bigint "company_id"
    t.string "signup_status"
    t.string "location"
    t.string "ambassador_id"
    t.string "referral_id"
    t.boolean "has_ambassador_badge", default: false
    t.datetime "last_login_at"
    t.string "otp_secret"
    t.string "otp_method"
    t.boolean "otp_required", default: false
    t.text "otp_backup_codes", default: [], array: true
    t.string "otp_email_code"
    t.datetime "otp_email_code_sent_at"
    t.string "role", default: "regular"
    t.boolean "access_disabled", default: false, null: false
    t.index ["company_id"], name: "index_recruiters_on_company_id"
    t.index ["email"], name: "index_recruiters_on_email", unique: true
    t.index ["reset_password_token"], name: "index_recruiters_on_reset_password_token", unique: true
  end

  create_table "repositories", force: :cascade do |t|
    t.integer "github_id", null: false
    t.string "name", null: false
    t.string "full_name", null: false
    t.text "description"
    t.string "language"
    t.jsonb "raw_payload", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["full_name"], name: "index_repositories_on_full_name"
    t.index ["github_id"], name: "index_repositories_on_github_id", unique: true
    t.index ["language"], name: "index_repositories_on_language"
  end

  create_table "saved_searches", force: :cascade do |t|
    t.string "search_name"
    t.string "url"
    t.boolean "send_notification", default: false
    t.bigint "provider_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["provider_id"], name: "index_saved_searches_on_provider_id"
  end

  create_table "skills", force: :cascade do |t|
    t.string "skill_name"
    t.bigint "provider_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["provider_id"], name: "index_skills_for_resume_on_provider_id"
    t.index ["provider_id"], name: "index_skills_on_provider_id"
  end

  create_table "spina_accounts", id: :serial, force: :cascade do |t|
    t.string "name"
    t.string "address"
    t.string "postal_code"
    t.string "city"
    t.string "phone"
    t.string "email"
    t.text "preferences"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.boolean "robots_allowed", default: false
    t.jsonb "json_attributes"
  end

  create_table "spina_attachment_collections", id: :serial, force: :cascade do |t|
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
  end

  create_table "spina_attachment_collections_attachments", id: :serial, force: :cascade do |t|
    t.integer "attachment_collection_id"
    t.integer "attachment_id"
  end

  create_table "spina_attachments", id: :serial, force: :cascade do |t|
    t.string "file"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
  end

  create_table "spina_image_collections", force: :cascade do |t|
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
  end

  create_table "spina_image_collections_images", id: :serial, force: :cascade do |t|
    t.integer "image_collection_id"
    t.integer "image_id"
    t.integer "position"
    t.index ["image_collection_id"], name: "index_spina_image_collections_images_on_image_collection_id"
    t.index ["image_id"], name: "index_spina_image_collections_images_on_image_id"
  end

  create_table "spina_images", force: :cascade do |t|
    t.integer "media_folder_id"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.index ["media_folder_id"], name: "index_spina_images_on_media_folder_id"
  end

  create_table "spina_layout_parts", id: :serial, force: :cascade do |t|
    t.string "title"
    t.string "name"
    t.integer "layout_partable_id"
    t.string "layout_partable_type"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.integer "account_id"
  end

  create_table "spina_line_translations", id: :serial, force: :cascade do |t|
    t.integer "spina_line_id", null: false
    t.string "locale", null: false
    t.string "content"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.index ["locale"], name: "index_spina_line_translations_on_locale"
    t.index ["spina_line_id"], name: "index_spina_line_translations_on_spina_line_id"
  end

  create_table "spina_lines", id: :serial, force: :cascade do |t|
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
  end

  create_table "spina_media_folders", force: :cascade do |t|
    t.string "name"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
  end

  create_table "spina_navigation_items", id: :serial, force: :cascade do |t|
    t.integer "page_id"
    t.integer "navigation_id", null: false
    t.integer "position", default: 0, null: false
    t.string "ancestry"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.string "url"
    t.string "url_title"
    t.string "kind", default: "page", null: false
    t.index ["page_id", "navigation_id"], name: "index_spina_navigation_items_on_page_id_and_navigation_id", unique: true
  end

  create_table "spina_navigations", id: :serial, force: :cascade do |t|
    t.string "name", null: false
    t.string "label", null: false
    t.boolean "auto_add_pages", default: false, null: false
    t.integer "position", default: 0, null: false
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["name"], name: "index_spina_navigations_on_name", unique: true
  end

  create_table "spina_options", id: :serial, force: :cascade do |t|
    t.string "value"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
  end

  create_table "spina_page_parts", id: :serial, force: :cascade do |t|
    t.string "title"
    t.string "name"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.integer "page_id"
    t.integer "page_partable_id"
    t.string "page_partable_type"
  end

  create_table "spina_page_translations", id: :serial, force: :cascade do |t|
    t.integer "spina_page_id", null: false
    t.string "locale", null: false
    t.string "title"
    t.string "menu_title"
    t.string "description"
    t.string "seo_title"
    t.string "materialized_path"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.string "url_title"
    t.index ["locale"], name: "index_spina_page_translations_on_locale"
    t.index ["spina_page_id"], name: "index_spina_page_translations_on_spina_page_id"
  end

  create_table "spina_pages", id: :serial, force: :cascade do |t|
    t.boolean "show_in_menu", default: true
    t.string "slug"
    t.boolean "deletable", default: true
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.string "name"
    t.boolean "skip_to_first_child", default: false
    t.string "view_template"
    t.string "layout_template"
    t.boolean "draft", default: false
    t.string "link_url"
    t.string "ancestry"
    t.integer "position"
    t.boolean "active", default: true
    t.integer "resource_id"
    t.jsonb "json_attributes"
    t.integer "ancestry_depth", default: 0
    t.integer "ancestry_children_count"
    t.integer "views_count", default: 0, null: false
    t.index ["resource_id"], name: "index_spina_pages_on_resource_id"
    t.index ["views_count"], name: "index_spina_pages_on_views_count"
  end

  create_table "spina_resources", force: :cascade do |t|
    t.string "name", null: false
    t.string "label"
    t.string "view_template"
    t.string "order_by"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.jsonb "slug", default: {}
    t.index ["name"], name: "index_spina_resources_on_name", unique: true
  end

  create_table "spina_rewrite_rules", id: :serial, force: :cascade do |t|
    t.string "old_path"
    t.string "new_path"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
  end

  create_table "spina_settings", id: :serial, force: :cascade do |t|
    t.string "plugin"
    t.jsonb "preferences", default: {}
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.index ["plugin"], name: "index_spina_settings_on_plugin"
  end

  create_table "spina_structure_items", id: :serial, force: :cascade do |t|
    t.integer "structure_id"
    t.integer "position"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["structure_id"], name: "index_spina_structure_items_on_structure_id"
  end

  create_table "spina_structure_parts", id: :serial, force: :cascade do |t|
    t.integer "structure_item_id"
    t.integer "structure_partable_id"
    t.string "structure_partable_type"
    t.string "name"
    t.string "title"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["structure_item_id"], name: "index_spina_structure_parts_on_structure_item_id"
    t.index ["structure_partable_id"], name: "index_spina_structure_parts_on_structure_partable_id"
  end

  create_table "spina_structures", id: :serial, force: :cascade do |t|
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
  end

  create_table "spina_text_translations", id: :serial, force: :cascade do |t|
    t.integer "spina_text_id", null: false
    t.string "locale", null: false
    t.text "content"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.index ["locale"], name: "index_spina_text_translations_on_locale"
    t.index ["spina_text_id"], name: "index_spina_text_translations_on_spina_text_id"
  end

  create_table "spina_texts", id: :serial, force: :cascade do |t|
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
  end

  create_table "spina_users", id: :serial, force: :cascade do |t|
    t.string "name"
    t.string "email"
    t.string "password_digest"
    t.boolean "admin", default: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.datetime "last_logged_in", precision: nil
    t.string "password_reset_token"
    t.datetime "password_reset_sent_at", precision: nil
  end

  create_table "trusted_devices", force: :cascade do |t|
    t.string "authenticatable_type", null: false
    t.bigint "authenticatable_id", null: false
    t.string "token_digest", null: false
    t.string "browser"
    t.string "device_type"
    t.string "ip_address"
    t.datetime "last_used_at"
    t.datetime "expires_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["authenticatable_type", "authenticatable_id"], name: "index_trusted_devices_on_authenticatable"
    t.index ["expires_at"], name: "index_trusted_devices_on_expires_at"
    t.index ["token_digest"], name: "index_trusted_devices_on_token_digest", unique: true
  end

  create_table "users", force: :cascade do |t|
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "reset_password_token"
    t.datetime "reset_password_sent_at"
    t.datetime "remember_created_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
  end

  create_table "work_experiences", force: :cascade do |t|
    t.string "job_title"
    t.string "company_name"
    t.string "work_country"
    t.string "work_city_state"
    t.string "work_start_month"
    t.string "work_start_year"
    t.string "work_end_month"
    t.string "work_end_year"
    t.string "description"
    t.boolean "currently_work_here", default: false
    t.bigint "provider_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["provider_id"], name: "index_work_experience_for_resume_on_provider_id"
    t.index ["provider_id"], name: "index_work_experiences_on_provider_id"
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "awards", "providers"
  add_foreign_key "certification_licenses", "providers"
  add_foreign_key "contact_informations", "providers"
  add_foreign_key "education_information", "providers"
  add_foreign_key "favorite_jobs", "jobs"
  add_foreign_key "favorite_jobs", "providers"
  add_foreign_key "guest_job_applications", "jobs"
  add_foreign_key "job_applications", "jobs"
  add_foreign_key "job_applications", "providers"
  add_foreign_key "job_daily_stats", "jobs"
  add_foreign_key "languages", "providers"
  add_foreign_key "professional_details", "providers"
  add_foreign_key "publications", "providers"
  add_foreign_key "recruiters", "companies"
  add_foreign_key "skills", "providers"
  add_foreign_key "work_experiences", "providers"
end
