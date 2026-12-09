--!strict
-- Per-key rate limiter for RemoteEvent handlers: `rate` requests per second, bursts up to `rate`.
export type Bucket = { rate: number, tokens: { [any]: number }, at: { [any]: number } }

local TokenBucket = {}

function TokenBucket.new(rate: number): Bucket
	return { rate = rate, tokens = {}, at = {} }
end

function TokenBucket.take(b: Bucket, key: any, now: number): boolean
	local tokens = b.tokens[key] or b.rate
	local last = b.at[key] or now
	tokens = math.min(b.rate, tokens + (now - last) * b.rate)
	b.at[key] = now
	if tokens >= 1 then
		b.tokens[key] = tokens - 1
		return true
	end
	b.tokens[key] = tokens
	return false
end

function TokenBucket.forget(b: Bucket, key: any)
	b.tokens[key] = nil
	b.at[key] = nil
end

return TokenBucket
