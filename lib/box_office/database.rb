# frozen_string_literal: true

require 'sqlite3'

module BoxOffice
  # Database class that wraps SQLite3::Database, turns on foreign keys and returns rows as hashes
  class Database
    attr_reader :path

    def initialize(path = default_path)
      @path = path.to_s
      @db = build_connection
    end

    def seed(schema_path: default_schema_path, seed_path: default_seed_path)
      @db.execute_batch(File.read(schema_path))
      @db.execute_batch(File.read(seed_path))
    end

    def execute(query, params = [])
      @db.execute(query, params)
    end

    def transaction(&block)
      raise ArgumentError, 'Block required' unless block

      @db.transaction(&block)
    end

    def changes
      @db.changes
    end

    def close
      @db.close unless @db.closed?
    end

    private

    def default_path
      File.expand_path('../../db/development.sqlite3', __dir__)
    end

    def build_connection
      db = SQLite3::Database.new(@path)
      db.results_as_hash = true
      db.execute('PRAGMA foreign_keys = ON;')
      db
    end

    def default_schema_path
      File.expand_path('../../db/schema.sql', __dir__)
    end

    def default_seed_path
      File.expand_path('../../db/seed.sql', __dir__)
    end
  end
end
