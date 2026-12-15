# typed: strict

class Superform::Rails::Form
  sig do
    params(_arg0: T.untyped, _arg1: T.untyped, _arg2: T.untyped)
      .returns(Superform::NamespaceCollection)
  end
  def collection(*_arg0, **_arg1, &_arg2); end
end

class Superform::NamespaceCollection
  extend T::Generic

  Elem = type_member { { fixed: Superform::Namespace } }

  sig do
    params(_arg0: T.nilable(T.proc.params(namespace: Superform::Namespace).void))
      .returns(T::Enumerator[Superform::Namespace])
  end
  def each(&_arg0); end
end

class Superform::Rails::Components::Base
  sig do
    params(_arg0: T.untyped, _arg1: T.untyped, _arg2: T.untyped)
      .returns(Superform::DOM)
  end
  def dom(*_arg0, **_arg1, &_arg2); end
end
