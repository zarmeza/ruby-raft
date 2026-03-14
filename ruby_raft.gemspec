Gem::Specification.new do |spec|
  spec.name          = "ruby_raft"
  spec.version       = "0.1.0"
  spec.authors       = ["Eleazar Meza"]
  spec.email         = ["meza.eleazar@gmail.com"]

  spec.summary       = "A Ruby implementation of the Raft consensus algorithm."
  spec.description   = "Minimal ruby gem implementation of Raft."
  spec.homepage      = "https://github.com/zarmeza/ruby_raft"
  spec.required_ruby_version = ">= 4.0"

  spec.files         = Dir.chdir(File.expand_path(__dir__)) do
    `git ls-files -z`.split("\x0").reject { |f| f.match(%r{\A(?:test|spec|features)/}) }
  end
  spec.bindir        = "exe"
  spec.executables   = spec.files.grep(%r{\Aexe/}) { |f| File.basename(f) }
  spec.require_paths = ["lib", "."]
  
  spec.add_development_dependency "rspec", "~> 3.12"
end
