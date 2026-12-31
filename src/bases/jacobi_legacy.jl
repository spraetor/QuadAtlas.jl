# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

"""
    JacobiPolySet([T,] domain::AbstractDomain, degree::Integer)

An orthogonal basis of the polynomials up to the total `degree` on the `domain`, made of products of
Jacobi polynomials, see [`AbstractPolySet`](@ref). The basis functions are not normalized: their
largest values grow exponentially with the degree. This basis is only kept for comparisons, use
[`ModalPolySet`](@ref) instead.
"""
struct JacobiPolySet{Ω<:AbstractDomain,T<:Real} <: AbstractPolySet
  domain::Ω
  degree::Int
  basis::Vector{Function}
  integrals::Vector{T}
end

JacobiPolySet(domain::AbstractDomain, degree::Integer) = JacobiPolySet(Float64, domain, degree)

domain(B::JacobiPolySet) = B.domain
degree(B::JacobiPolySet) = B.degree
ctype(::JacobiPolySet{Ω,T}) where {Ω,T} = T
Base.length(B::JacobiPolySet) = length(B.basis)
moments(B::JacobiPolySet) = B.integrals

function evaluate!(values::AbstractVector, B::JacobiPolySet, x::AbstractVector)
  length(values) == length(B) || throw(DimensionMismatch("The basis has $(length(B)) functions, got $(length(values)) values."))
  for (i, f) in enumerate(B.basis)
    values[i] = f(x)
  end
  return values
end


# Specialization for Line domain
function JacobiPolySet(::Type{T}, domain::Line, degree::Integer) where T
  basis = Function[]
  for i in 0:degree
    push!(basis, (x) -> _jacobi(i, x[1]))
  end

  integrals = zeros(T,length(basis))
  integrals[1] = 2
  return JacobiPolySet(domain, Int(degree), basis, integrals)
end


# Specialization for Triangle domain
function JacobiPolySet(::Type{T}, domain::Triangle, degree::Integer) where T
  basis = Function[]
  for i in 0:degree
    for j in 0:degree-i
      push!(basis, (x) -> let a = 2(1+x[1])/max(1-x[2], eps(T))-1,
                              b = x[2]
        sqrt(T(2))*_jacobi(i, a)*_jacobi(j,2i+1,0, b)*(1-b)^i
        end)
    end
  end

  integrals = zeros(T,length(basis))
  integrals[1] = 2*sqrt(T(2))
  return JacobiPolySet(domain, Int(degree), basis, integrals)
end


# Specialization for Quadrilateral domain
function JacobiPolySet(::Type{T}, domain::Quadrilateral, degree::Integer) where T
  basis = Function[]
  for i in 0:degree
    for j in 0:degree-i
      push!(basis, (x) -> _jacobi(i, x[1])*_jacobi(j, x[2]))
    end
  end

  integrals = zeros(T,length(basis))
  integrals[1] = 4
  return JacobiPolySet(domain, Int(degree), basis, integrals)
end


# Specialization for Tetrahedron domain
function JacobiPolySet(::Type{T}, domain::Tetrahedron, degree::Integer) where T
  basis = Function[]
  for i in 0:degree
    for j in 0:degree-i
      for k in 0:degree-i-j
        # On the edge with x[2]+x[3] = 0, all functions with i > 0 are zero, so any finite a is correct.
        push!(basis, (x) -> let d = x[2]+x[3],
                                a = iszero(d) ? -one(d) : -2(1+x[1])/d-1,
                                b = 2(1+x[2])/max(1-x[3], eps(T))-1,
                                c = x[3]
          sqrt(T(8))*_jacobi(i, a)*_jacobi(j,2i+1,0, b)*_jacobi(k,2i+2j+2,0, c) * (1-b)^i * (1-c)^(i+j)
          end)
      end
    end
  end

  integrals = zeros(T,length(basis))
  integrals[1] = 4*sqrt(T(8))/3
  return JacobiPolySet(domain, Int(degree), basis, integrals)
end


# Specialization for Prism domain
function JacobiPolySet(::Type{T}, domain::Prism, degree::Integer) where T
  basis = Function[]
  for i in 0:degree
    for j in 0:degree-i
      for k in 0:degree-i-j
        push!(basis, (x) -> let a = 2(1+x[1])/max(1-x[2], eps(T))-1,
                                b = x[2],
                                c = x[3]
          sqrt(T(2))*_jacobi(i, a)*_jacobi(j,2i+1,0, b)*_jacobi(k, c)*(1-b)^i
          end)
      end
    end
  end

  integrals = zeros(T,length(basis))
  integrals[1] = 4*sqrt(T(2))
  return JacobiPolySet(domain, Int(degree), basis, integrals)
end


# Specialization for Pyramid domain
function JacobiPolySet(::Type{T}, domain::Pyramid, degree::Integer) where T
  basis = Function[]
  for i in 0:degree
    for j in 0:degree-i
      for k in 0:degree-i-j
        push!(basis, (x) -> let a = 2x[1]/max(1-x[3], eps(T)),
                                b = 2x[2]/max(1-x[3], eps(T)),
                                c = x[3]
          2*_jacobi(i, a)*_jacobi(j, b)*_jacobi(k,2i+2j+2,0, c)*(1-c)^(i+j)
          end)
      end
    end
  end

  integrals = zeros(T,length(basis))
  integrals[1] = T(16)/T(3)
  return JacobiPolySet(domain, Int(degree), basis, integrals)
end


# Specialization for Hexahedron domain
function JacobiPolySet(::Type{T}, domain::Hexahedron, degree::Integer) where T
  basis = Function[]
  for i in 0:degree
    for j in 0:degree-i
      for k in 0:degree-i-j
        push!(basis, (x) -> _jacobi(i, x[1])*_jacobi(j, x[2])*_jacobi(k, x[3]))
      end
    end
  end

  integrals = zeros(T,length(basis))
  integrals[1] = 8
  return JacobiPolySet(domain, Int(degree), basis, integrals)
end


# Evaluate the jacobi polynomial P_N^{a,b}(x) in all x∈X
function _jacobi(N::Integer,a,b,x)
  @assert N >= 0
  @assert a > -1 && b > -1

  P0 = one(x)
  if N == 0
    return P0
  end

  P1 = ((a - b) + (a + b + 2)*x)/2
  if N == 1
    return P1
  end

  P2 = zero(x)
  for n in 1:N-1
    a1 = 2(n+1)*(n+a+b+1)*(2n+a+b)
    a2 = (2n+a+b+1)*(a^2-b^2)
    a3 = (2n+a+b)*(2n+a+b+1)*(2n+a+b+2)
    a4 = 2(n+a)*(n+b)*(2n+a+b+2)

    P2 = ((a2 + a3*x)*P1 - a4*P0)/a1
    P0, P1 = P1, P2
  end

  return P2
end

# Evaluate the jacobi polynomial P_N^{a,b}(x) for all x∈X
function _jacobi(N::Integer,a,b,X::AbstractVector)
  map(x -> _jacobi(N,a,b,x), X)
end

# Evaluate the jacobi polynomial P_N^{0,0}(x) in x∈X
function _jacobi(N::Integer,x)
  @assert N >= 0

  P0 = one(x)
  if N == 0
    return P0
  end

  P1 = copy(x)
  if N == 1
    return P1
  end

  P2 = zero(x)
  for n in 1:N-1
    P2 = (((2n+1)*x)*P1 - n*P0)/(n+1)
    P0, P1 = P1, P2
  end

  return P2
end

# Evaluate the Jacobi polynomial P_N^{0,0}(x) in all x∈X
function _jacobi(N::Integer,X::AbstractVector)
  map(x -> _jacobi(N,x), X)
end

