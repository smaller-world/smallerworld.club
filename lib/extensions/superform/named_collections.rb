# typed: true
# frozen_string_literal: true

require "superform"

class Superform::Namespace
  class NamedCollection < Superform::NamespaceCollection
    def initialize(reader, name:, parent:, &template)
      @reader = reader
      super(name.to_sym, parent:, &template)
    end

    private

    def parent_collection
      parent.object.public_send(@reader)
    end
  end

  module NamedCollections
    def collection(key, name: nil, &template)
      return super(key, &template) unless name

      # A separate field may already use the submitted name to display errors.
      @children[[ key, name ]] ||= NamedCollection.new(key, name:, parent: self, &template)
    end
  end

  prepend NamedCollections
end
